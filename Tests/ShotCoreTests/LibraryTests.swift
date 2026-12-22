import Foundation
import Testing
@testable import ShotCore

private func stamp(_ path: String, file: Int64, modified: Double = 1, taken: Double? = nil, cloud: Bool = false) -> FileStamp {
    FileStamp(path: path, file: file, size: 10, modified: modified, taken: taken ?? Double(file), isOnlyInCloud: cloud)
}

private func reading(_ lines: String...) -> Reading {
    Reading(width: 100, height: 100, lines: lines.enumerated().map { TextLine(text: $1, box: Box(x: 0, y: Double($0) * 20, width: 90, height: 18)) })
}

/// 글자를 정해 준 이미지들로 라이브러리를 만든다. 뒤에 온 것이 더 최근이다.
private func library(_ texts: [String]) async throws -> (Library, Int64) {
    let library = try Library(at: nil)
    let folder = try await library.addFolder(URL(filePath: "/가짜/폴더", directoryHint: .isDirectory)).id
    try await library.reconcile(folder: folder, with: texts.indices.map { stamp("\($0).png", file: Int64($0 + 1)) })
    while let job = try await library.nextJob() {
        let number = Int(job.url.deletingPathExtension().lastPathComponent)!
        try await library.save(Reading(width: 100, height: 100, lines: texts[number].split(separator: "\n").enumerated().map {
            TextLine(text: String($1), box: Box(x: 0, y: Double($0) * 20, width: 90, height: 18))
        }), for: job)
    }
    return (library, folder)
}

private func names(_ results: SearchResults) -> [String] { results.results.map { $0.shot.url.deletingPathExtension().lastPathComponent } }

@Suite struct SearchTests {
    @Test func findsTwoSyllableWords() async throws {
        let (library, _) = try await library(["환불 안내", "배송 조회"])
        #expect(names(try await library.search("환불")) == ["0"])
        // "환"과 "회"를 치는 도중에는 화면에 "호"가 보인다.
        #expect(Set(names(try await library.search("호"))) == ["0", "1"])
        #expect(names(try await library.search("코")) == [])
        #expect(names(try await library.search("배")) == ["1"])
    }

    @Test func realOccurrencesComeBeforeAccidentalOnes() async throws {
        // "지도"가 "버지 도착"에 걸쳐서도 맞는다.
        let (library, _) = try await library(["아버지 도착", "지도 보기", "지독한 감기"])
        let found = names(try await library.search("지도"))
        #expect(found.first == "1")
        #expect(Set(found) == ["0", "1", "2"])
    }

    @Test func newestFirstWhenAsked() async throws {
        let (library, _) = try await library(["요금 안내", "요금", "요금 요금 요금"])
        #expect(names(try await library.search("요금", order: .newest)) == ["2", "1", "0"])
    }

    @Test func emptyQueryShowsRecentOnes() async throws {
        let (library, _) = try await library(["하나", "둘", "셋"])
        #expect(names(try await library.search("  ")) == ["2", "1", "0"])
        #expect(names(try await library.search("", limit: 1)) == ["2"])
    }

    @Test func saysWhenItReadTheQueryDifferently() async throws {
        let (library, _) = try await library(["와이파이 비밀번호", "오늘의 환율"])
        let layout = try await library.search("dhkdlvkdl")
        #expect(names(layout) == ["0"] && layout.reading == "와이파이" && layout.results[0].kind == .otherLayout)
        let typo = try await library.search("환률 정보")
        #expect(names(typo) == ["1"] && typo.results[0].kind == .someWords)
        let exact = try await library.search("환율")
        #expect(exact.reading == nil && exact.results[0].kind == .asTyped)
        let corrected = try await library.search("오늘의 환률")
        #expect(corrected.reading == "오늘의환율" || corrected.reading == "오늘의 환율")
        #expect(try await library.search("환률", correctingTypos: false).results.isEmpty)
    }

    @Test(arguments: ["\"", "'; DROP TABLE shot; --", "*", "AND OR NOT", "a\"b*", "(", "ㅇ", "…", String(repeating: "가나다라 ", count: 400)])
    func oddQueriesDoNotFail(_ query: String) async throws {
        let (library, _) = try await library(["보통 글자 and or not", "a b"])
        _ = try await library.search(query)
    }

    @Test func marksWhatMatched() async throws {
        let (library, _) = try await library(["오전 10시에 위내\n시경 검사\n요금 표를 보세요"])
        func marked(_ query: String) async throws -> [String] {
            try await library.search(query).results.flatMap { result in result.highlights.map { String(result.shot.lines[$0.line].text[$0.range]) } }
        }
        #expect(try await marked("위내시경") == ["위내", "시경"])
        #expect(try await marked("요금표") == ["요금 표"])
        #expect(try await marked("요금ㅍ") == ["요금 표"])
        #expect(try await marked("검사") == ["검사"])
    }
}

@Suite struct ReconcileTests {
    @Test func renamingKeepsTheText() async throws {
        let (library, folder) = try await library(["요금 안내"])
        try await library.reconcile(folder: folder, with: [stamp("새 이름.png", file: 1)])
        #expect(names(try await library.search("요금")) == ["새 이름"])
        #expect(try await library.counts().waiting == 0)
    }

    @Test func swappingNamesKeepsBothTexts() async throws {
        let (library, folder) = try await library(["요금 안내", "배송 조회"])
        try await library.reconcile(folder: folder, with: [stamp("1.png", file: 1), stamp("0.png", file: 2)])
        // 같은 이름에 다른 파일이 왔으므로 다시 읽을 대상이 된다. 틀린 글자가 남아 있으면 안 된다.
        for (query, expected) in [("요금", "1"), ("배송", "0")] {
            let found = names(try await library.search(query))
            #expect(found.isEmpty || found == [expected])
        }
    }

    @Test func editingReadsAgainAndDeletingForgets() async throws {
        let (library, folder) = try await library(["요금 안내", "배송 조회"])
        #expect(try await library.reconcile(folder: folder, with: [stamp("0.png", file: 1), stamp("1.png", file: 2)]) == false)
        try await library.reconcile(folder: folder, with: [stamp("0.png", file: 1, modified: 2)])
        #expect(try await library.search("요금").results.isEmpty)
        #expect(try await library.search("배송").results.isEmpty)
        let counts = try await library.counts()
        #expect(counts.waiting == 1 && counts.total == 1)
    }

    @Test func fileThatIsOnlyInTheCloudIsNotRead() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, cloud: true)])
        #expect(try await library.nextJob() == nil)
        #expect(try await library.counts().onlyInCloud == 1)
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        #expect(try await library.nextJob() != nil)
    }

    @Test func givesUpAfterThreeAttempts() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        for _ in 1...Library.maximumAttempts { #expect(try await library.nextJob() != nil) }
        #expect(try await library.nextJob() == nil)
        #expect(try await library.counts().failed == 1)
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, modified: 5)])
        #expect(try await library.nextJob() != nil)
    }

    @Test func lateResultForAChangedFileIsDropped() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        let job = try #require(try await library.nextJob())
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, modified: 9)])
        try await library.save(reading("옛날 글자"), for: job)
        #expect(try await library.search("옛날").results.isEmpty)
        #expect(try await library.counts().waiting == 1)
    }

    @Test func removingAFolderForgetsItsText() async throws {
        let (library, folder) = try await library(["요금 안내"])
        try await library.removeFolder(folder)
        #expect(try await library.search("요금").results.isEmpty)
        #expect(try await library.counts().total == 0)
    }
}

@Suite struct PrivacyTests {
    /// 지운 글자가 디스크 어디에도 남지 않는지, 파일을 직접 열어 확인한다.
    @Test(arguments: ["file", "folder", "all"]) func deletedTextIsGoneFromDisk(_ way: String) async throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: place) }
        let secret = "비밀번호는호랑이", secretKeys = String(scalars: Hangul.keys(of: Array("호랑이".unicodeScalars)))
        let library = try Library(at: place.appending(path: "library.sqlite"))
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        var stamps = (1...40).map { stamp("\($0).png", file: Int64($0)) }
        try await library.reconcile(folder: folder, with: stamps)
        while let job = try await library.nextJob() {
            try await library.save(reading(job.url.lastPathComponent == "7.png" ? secret : "평범한 글자 \(job.id)"), for: job)
        }
        #expect(try await library.search("호랑이").results.count == 1)
        switch way {
        case "file": stamps.removeAll { $0.path == "7.png" }; try await library.reconcile(folder: folder, with: stamps)
        case "folder": try await library.removeFolder(folder)
        default: try await library.deleteAllText()
        }
        #expect(try await library.search("호랑이").results.isEmpty)
        for file in try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil) {
            let bytes = try Data(contentsOf: file)
            #expect(bytes.range(of: Data("호랑이".utf8)) == nil, "\(file.lastPathComponent)에 글자가 남음")
            #expect(bytes.range(of: Data(secretKeys.utf8)) == nil, "\(file.lastPathComponent)에 자모가 남음")
        }
    }

    @Test func onlyTheOwnerCanReadTheFiles() async throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: place) }
        let library = try Library(at: place.appending(path: "library.sqlite"))
        try await library.addFolder(URL(filePath: "/가짜"))
        for file in try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil) {
            let mode = try FileManager.default.attributesOfItem(atPath: file.path(percentEncoded: false))[.posixPermissions] as? Int
            #expect(mode == 0o600, "\(file.lastPathComponent)")
        }
        #expect(try place.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }
}
