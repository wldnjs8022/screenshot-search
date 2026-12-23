import CoreGraphics
import CoreText
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import ShotCore

/// 시험이 끝나면 지워지는 폴더.
final class TemporaryFolder {
    let url: URL
    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
    deinit { try? FileManager.default.removeItem(at: url) }
    func file(_ name: String) -> URL { url.appending(path: name) }
}

/// 글자를 적은 이미지를 만든다. 위치는 왼쪽 위에서 잰 픽셀.
private func draw(_ texts: [(String, x: Double, y: Double)], width: Int, height: Int, size: Double, dotsPerInch: Double = 144,
                  orientation: Int = 1, transparent: Bool = false, gray: Double = 0.1, to url: URL) throws {
    let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    if !transparent {
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
    let font = CTFontCreateUIFontForLanguage(.system, size, "ko" as CFString)!
    for (text, x, y) in texts {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: gray, alpha: 1),
        ]))
        context.textPosition = CGPoint(x: x, y: Double(height) - y - size)
        CTLineDraw(line, context)
    }
    let destination = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, try #require(context.makeImage()), [
        kCGImagePropertyDPIWidth: dotsPerInch, kCGImagePropertyDPIHeight: dotsPerInch, kCGImagePropertyOrientation: orientation,
    ] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination))
}

@Suite struct TextReaderTests {
    @Test(arguments: [(2560, 2560, 160), (2561, 2560, 160), (5120, 2560, 160), (30_000, 1280, 80), (1, 1280, 80), (3024, 2560, 160)])
    func piecesCoverEverything(_ length: Int, _ side: Int, _ overlap: Int) {
        let pieces = TextReader.cuts(length, side: side, overlap: overlap)
        #expect(pieces.first?.lowerBound == 0 && pieces.last?.upperBound == length)
        #expect(pieces.allSatisfy { $0.count <= side && !$0.isEmpty })
        for (left, right) in zip(pieces, pieces.dropFirst()) { #expect(left.upperBound - right.lowerBound >= overlap) }
    }

    @Test func lineReadTwiceIsKeptOnce() {
        func line(_ text: String, _ x: Double, _ width: Double) -> TextLine { TextLine(text: text, box: Box(x: x, y: 10, width: width, height: 20)) }
        #expect(TextReader.merge([[line("결제 내", 0, 80)], [line("결제 내역 확인", 0, 160)]]).map(\.text) == ["결제 내역 확인"])
        #expect(TextReader.merge([[line("같은 줄", 0, 80)], [line("같은 줄", 1, 80)]]).count == 1)
        // 한 조각 안에서 겹친 것은 원래 두 줄이다.
        #expect(TextReader.merge([[line("하나", 0, 80), line("하나", 1, 80)], []]).count == 2)
    }

    /// 큰 화면 곳곳의 작은 글자를, 조각이 겹치는 곳까지 한 번씩만 읽는다.
    @Test func smallTextOnALargeScreen() throws {
        let folder = try TemporaryFolder()
        let words = ["환불 규정", "배송 조회", "회의 일정", "비밀번호", "결제 내역", "여권 번호", "주차 요금", "예약 확인", "할인 쿠폰", "서버 오류", "출금 계좌", "진료 기록"]
        let texts = words.enumerated().map { ($1, x: Double($0 % 4) * 1270 + 60, y: Double($0 / 4) * 1270 + 130) }
        try draw(texts, width: 5120, height: 2880, size: 24, to: folder.file("a.png"))
        let reading = try TextReader.read(folder.file("a.png"))
        #expect(reading.width == 5120 && reading.height == 2880)
        #expect(reading.lines.map { $0.text.filter { $0 != " " } }.sorted() == words.map { $0.filter { $0 != " " } }.sorted())
        for (word, x, y) in texts {
            let line = try #require(reading.lines.first { $0.text.filter { $0 != " " } == word.filter { $0 != " " } })
            #expect(abs(line.box.x - x) < 12 && line.box.y > y - 12 && line.box.maxY < y + 48, "\(word)의 위치")
        }
    }

    /// 넓은 화면에 짧은 말만 몇 개 떨어져 있는 경우. 언어를 자동으로만 알아내게 하면 한자로 읽거나 빠뜨린다.
    @Test(arguments: [22.0, 26, 34]) func shortWordsFarApart(_ size: Double) throws {
        let folder = try TemporaryFolder()
        let words = ["여권 번호", "주차 요금", "할인 쿠폰", "서버 오류", "출금 계좌", "가스 점검", "택배 보관", "연차 사용", "보험 청구", "숙소 위치", "혈압 수치", "전기 요금"]
        for part in [words[..<6], words[6...]] {
            try draw(part.enumerated().map { ($1, x: Double($0 % 2) * 1280 + 60, y: Double($0 / 2) * 390 + 60) }, width: 2560, height: 1560, size: size, to: folder.file("a.png"))
            #expect(try TextReader.read(folder.file("a.png")).lines.map { $0.text.filter { $0 != " " } }.sorted() == part.map { $0.filter { $0 != " " } }.sorted())
        }
    }

    @Test func twoReadingsOfTheSameLineBecomeOne() {
        func line(_ text: String, y: Double = 10) -> TextLine { TextLine(text: text, box: Box(x: 0, y: y, width: 100, height: 20)) }
        func combined(_ fixed: [TextLine], _ detected: [TextLine]) -> [String] { TextReader.combine(fixed: fixed, detected: detected).map(\.text) }
        #expect(combined([line("출금 계좌")], [line("叁音列邳")]) == ["출금 계좌"])
        #expect(combined([line("d0cker run")], [line("docker run")]) == ["docker run"])
        #expect(combined([line("비번 abc")], [line("비번 abC")]) == ["비번 abC"])
        #expect(combined([line("니혼고")], [line("にほんご")]) == ["にほんご"])
        #expect(combined([line("하나")], [line("둘", y: 200)]) == ["하나", "둘"])
        #expect(combined([], [line("하나")]) == ["하나"])
    }

    /// 왼쪽은 러시아 글자가 섞인 것이다. 눈으로는 구별되지 않는다.
    @Test func lookalikeLettersBecomeLatin() {
        #expect(TextReader.latin("\u{410}\u{422}\u{420}.") == "ATP.")
        #expect(TextReader.latin("$ \u{441}p /Volumes") == "$ cp /Volumes")
        #expect(TextReader.latin("Привет ATP") == "Привет ATP")
        #expect(TextReader.latin("요금 plan") == "요금 plan")
    }

    @Test func transparentAndRotatedImages() throws {
        let folder = try TemporaryFolder()
        for gray in [0.0, 1.0] {
            try draw([("투명한 배경의 글자", x: 60, y: 60)], width: 900, height: 300, size: 40, transparent: true, gray: gray, to: folder.file("clear.png"))
            #expect(try TextReader.read(folder.file("clear.png")).lines.map(\.text) == ["투명한 배경의 글자"])
        }
        // 방향 정보만 바꾼 파일은 세로로 세워서 읽는다.
        try draw([("돌아간 사진", x: 60, y: 60)], width: 900, height: 300, size: 40, orientation: 6, to: folder.file("turned.png"))
        let turned = try TextReader.read(folder.file("turned.png"))
        #expect(turned.width == 300 && turned.height == 900)
    }

    /// 읽는 사이에 이름이 바뀌거나 파일이 천천히 와도 그대로 읽는다. 파이프는 연 사람만 읽을 수 있으므로, 주소로 다시 열면 아무것도 읽지 못한다.
    @Test func renamingWhileReadingLosesNothing() throws {
        let folder = try TemporaryFolder(), pipe = folder.file("a.png").path, later = folder.file("새 이름.png").path
        try draw([("이름이 바뀐 화면", x: 60, y: 60)], width: 900, height: 300, size: 40, to: folder.file("원본.png"))
        let data = try Data(contentsOf: folder.file("원본.png"))
        try #require(mkfifo(pipe, 0o600) == 0)
        Thread.detachNewThread {
            // 읽는 쪽이 열 때까지 여기서 기다린다.
            let file = open(pipe, O_WRONLY)
            _ = fcntl(file, F_SETNOSIGPIPE, 1)
            rename(pipe, later)
            let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
            for start in stride(from: 0, to: data.count, by: data.count / 4 + 1) {
                try? handle.write(contentsOf: data[start..<min(start + data.count / 4 + 1, data.count)])
                usleep(50_000)
            }
        }
        var news = 0
        #expect(try TextReader.read(URL(filePath: pipe)) { news += 1 }.lines.map(\.text) == ["이름이 바뀐 화면"])
        #expect(news >= 5, "조금씩이라도 오면 멈춘 것이 아니라고 알린다")
    }

    /// 글자를 찾는 동안 파일을 열어 두면, 읽는 내내 외장 디스크를 꺼낼 수 없다.
    @Test func closesTheFileBeforeLookingForText() throws {
        let folder = try TemporaryFolder(), name = "\(UUID().uuidString).png"
        try draw([("열린 파일", x: 60, y: 60)], width: 900, height: 300, size: 40, to: folder.file(name))
        let path = UnsafeMutablePointer<CChar>.allocate(capacity: Int(MAXPATHLEN))
        defer { path.deallocate() }
        var isOpen: [Bool] = []
        _ = try TextReader.read(folder.file(name)) {
            isOpen.append((0..<256).contains { fcntl($0, F_GETPATH, path) == 0 && String(cString: path).hasSuffix(name) })
        }
        #expect(isOpen == [true, false], "파일을 읽을 때 한 번, 글자를 찾은 뒤에 한 번")
    }

    @Test func brokenFilesAreErrors() throws {
        let folder = try TemporaryFolder()
        try Data("그림이 아님".utf8).write(to: folder.file("a.png"))
        #expect(throws: TextReader.Failure.notAnImage) { try TextReader.read(folder.file("a.png")) }
        #expect(throws: TextReader.Failure.couldNotOpen) { try TextReader.read(folder.file("없음.png")) }
        // 그 파일만 열 권한이 없으면 다시 해 봐도 같다. 폴더를 열 수 없으면 파일 탓이 아니다.
        chmod(folder.file("a.png").path, 0)
        #expect(throws: TextReader.Failure.notAnImage) { try TextReader.read(folder.file("a.png")) }
        chmod(folder.url.path, 0)
        #expect(throws: TextReader.Failure.couldNotOpen) { try TextReader.read(folder.file("a.png")) }
        chmod(folder.url.path, 0o700)
    }
}

@Suite struct WorkerTests {
    private func shell(_ script: String, timeout: TimeInterval = 10) -> Worker {
        Worker(executable: URL(filePath: "/bin/sh"), arguments: ["-c", script], timeout: timeout)
    }
    private let answer = #"{"reading":{"width":1,"height":2,"lines":[]}}"#

    @Test func answersManyRequestsFromOneProcess() async throws {
        let folder = try TemporaryFolder(), log = folder.file("starts").path
        let worker = shell("echo x >> '\(log)'; while read line; do echo '\(answer)'; done")
        for _ in 0..<5 { #expect(try await worker.read(URL(filePath: "/a.png")).height == 2) }
        await worker.rest()
        #expect(try await worker.read(URL(filePath: "/a.png")).height == 2)
        #expect(try String(contentsOfFile: log, encoding: .utf8) == "x\nx\n")
    }

    @Test func startsAgainAfterACrash() async throws {
        let folder = try TemporaryFolder(), mark = folder.file("crashed").path
        let worker = shell("read line; if [ -e '\(mark)' ]; then echo '\(answer)'; else touch '\(mark)'; kill -KILL $$; fi")
        await #expect(throws: Worker.Failure.crashed) { try await worker.read(URL(filePath: "/a.png")) }
        #expect(try await worker.read(URL(filePath: "/a.png")).width == 1)
    }

    @Test func stopsAProcessThatHangs() async throws {
        await #expect(throws: Worker.Failure.tookTooLong) { try await shell("read line; exec sleep 30", timeout: 0.3).read(URL(filePath: "/a.png")) }
    }

    /// 디스크가 대답하지 않으면 프로세스는 SIGKILL로도 끝나지 않고 파이프도 닫히지 않는다. 여기서는 손자 프로세스가 파이프를 쥐고 있게 한다.
    @Test func doesNotWaitForAProcessThatCannotDie() async throws {
        let start = ContinuousClock.now
        await #expect(throws: Worker.Failure.tookTooLong) { try await shell("read line; sleep 20 2>/dev/null; echo", timeout: 0.3).read(URL(filePath: "/a.png")) }
        #expect(ContinuousClock.now - start < .seconds(10))
    }

    /// 큰 이미지는 오래 걸려도, 조각을 읽을 때마다 소식이 오면 기다린다.
    @Test func waitsAsLongAsThereIsNews() async throws {
        let worker = shell("read line; for i in 1 2 3 4 5 6 7 8; do sleep 0.4; echo; done; echo '\(answer)'", timeout: 2.5)
        #expect(try await worker.read(URL(filePath: "/a.png")).height == 2)
    }

    /// 쉬는 동안 죽은 프로세스에 쓰더라도 앱은 끝나지 않는다.
    @Test func survivesAProcessThatDiedWhileIdle() async throws {
        let worker = shell("read line; echo '\(answer)'")
        for _ in 0..<20 { _ = try? await worker.read(URL(filePath: "/a.png")) }
        await worker.rest()
        #expect(try await worker.read(URL(filePath: "/a.png")).width == 1)
    }

    @Test func tellsABrokenReaderFromABadImage() async throws {
        #expect(await shell("read line; echo '\(answer)'").isWorking())
        #expect(await !shell(#"while read line; do echo '{"problem":"couldNotRecognize"}'; done"#).isWorking())
        #expect(await !shell("exit 1").isWorking())
        #expect(await !Worker(executable: URL(filePath: "/없는/파일")).isWorking())
    }

    @Test func reportsWhatCannotBeRead() async throws {
        let worker = shell(#"while read line; do echo '{"problem":"notAnImage"}'; done"#)
        await #expect(throws: Worker.Failure.unreadable(.notAnImage)) { try await worker.read(URL(filePath: "/a.png")) }
        await #expect(throws: Worker.Failure.notPermitted) { try await shell(#"read line; echo '{"problem":"notPermitted"}'"#).read(URL(filePath: "/a.png")) }
        await #expect(throws: (any Error).self) { try await shell("read line; echo 이상한 답").read(URL(filePath: "/a.png")) }
        await #expect(throws: (any Error).self) { try await Worker(executable: URL(filePath: "/없는/파일")).read(URL(filePath: "/a.png")) }
    }

    /// 실제로 쓰는 프로세스로, 한글 이름의 파일을 읽는다.
    @Test func realProcess() async throws {
        let folder = try TemporaryFolder()
        let file = folder.file("스크린샷 2026-12-22 오후 9.00.00.png")
        try draw([("진료 예약 확인", x: 60, y: 60)], width: 900, height: 300, size: 40, to: file)
        let tool = Bundle(for: TemporaryFolder.self).bundleURL.deletingLastPathComponent().appending(path: "shotsearch")
        let worker = Worker(executable: tool)
        #expect(try await worker.read(file).lines.map(\.text) == ["진료 예약 확인"])
        await #expect(throws: Worker.Failure.unreadable(.couldNotOpen)) { try await worker.read(folder.file("없음.png")) }
        #expect(await worker.isWorking())
        #expect(try await worker.read(file).lines.count == 1)
    }
}
