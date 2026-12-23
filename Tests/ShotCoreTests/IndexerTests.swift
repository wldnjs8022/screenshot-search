import Foundation
import Synchronization
import Testing
@testable import ShotCore

/// 파일에 적힌 글자를 이미지에서 읽은 것처럼 돌려준다. "죽음"이라고 적힌 파일에서는 늘 죽고, "나중에"로 시작하는 것은 마지막 기회에만 읽힌다.
/// "멈춤"은 늘, "처음에 멈춤"으로 시작하는 것은 처음에만 너무 오래 걸린다.
private actor FakeReader: ImageReader {
    private(set) var read: [String] = []
    private(set) var rests = 0
    /// 어느 이미지를 읽어도 나는 오류.
    private var trouble: Worker.Failure?
    func setTrouble(_ trouble: Worker.Failure?) { self.trouble = trouble }
    func isWorking() -> Bool { trouble == nil }
    private let delay: Duration
    private var accident: (number: Int, happen: @Sendable () -> Void)?
    init(delay: Duration = .zero) { self.delay = delay }
    /// `number`번째 이미지를 읽기 직전에 일어날 일.
    func before(_ number: Int, _ happen: @escaping @Sendable () -> Void) { accident = (number, happen) }

    func read(_ url: URL) async throws -> Reading {
        read.append(url.lastPathComponent)
        if delay > .zero { try await Task.sleep(for: delay) }
        if let accident, accident.number == read.count { accident.happen() }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { throw Worker.Failure.unreadable(.couldNotOpen) }
        if text == "죽음" { throw Worker.Failure.crashed }
        let tries = read.count { $0 == url.lastPathComponent }
        if text == "멈춤" || text.hasPrefix("처음에 멈춤") && tries == 1 { throw Worker.Failure.tookTooLong }
        if text == "깨짐" { throw Worker.Failure.unreadable(.notAnImage) }
        if text == "못 읽음" || text.hasPrefix("나중에") && tries < Library.maximumAttempts { throw Worker.Failure.unreadable(.couldNotRecognize) }
        if let trouble { throw trouble }
        return Reading(width: 1, height: 1, lines: [TextLine(text: text, box: Box(x: 0, y: 0, width: 1, height: 1))])
    }
    func rest() { rests += 1 }
}

private struct Setup {
    let folder: TemporaryFolder
    let library: Library
    let reader: FakeReader
    let indexer: Indexer

    init(everyImage: Bool = true, delay: Duration = .zero, library: Library? = nil, scanner: FolderScanner = FolderScanner(), patience: Duration = .seconds(3)) async throws {
        folder = try TemporaryFolder()
        self.library = try library ?? Library(at: nil)
        let library = self.library
        try await library.addFolder(folder.url, includingEveryImage: everyImage)
        reader = FakeReader(delay: delay)
        indexer = Indexer(library: library, reader: reader, scanner: scanner, restAfter: .milliseconds(20), patience: patience)
    }

    func write(_ name: String, _ text: String) throws { try Data(text.utf8).write(to: folder.file(name)) }
    func names(_ query: String) async throws -> [String] { try await library.search(query).results.map { $0.shot.url.lastPathComponent }.sorted() }
    func index() async { await indexer.scan(); await indexer.waitUntilDone() }
    /// 마지막으로 알린 상태. 앞서 물어본 뒤로 새로 알린 것이 없으면 기다린다.
    func status() async -> Indexer.Status { for await status in indexer.updates { return status }; return Indexer.Status() }
    /// 폴더 감시로 바뀔 때까지 기다린다.
    func wait(until condition: () async throws -> Bool) async throws -> Bool {
        for _ in 0..<250 { if try await condition() { return true }; try await Task.sleep(for: .milliseconds(20)) }
        return false
    }
}

@Suite struct IndexerTests {
    @Test func addsEditsRenamesAndDeletes() async throws {
        let setup = try await Setup()
        try setup.write("a.png", "요금 안내")
        try setup.write("b.png", "배송 조회")
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])

        try FileManager.default.moveItem(at: setup.folder.file("a.png"), to: setup.folder.file("새 이름.png"))
        try setup.write("b.png", "환불 규정")
        await setup.index()
        #expect(try await setup.names("요금") == ["새 이름.png"])
        #expect(try await setup.names("배송") == [])
        #expect(try await setup.names("환불") == ["b.png"])
        #expect(await setup.reader.read.sorted() == ["a.png", "b.png", "b.png"], "이름만 바뀐 파일은 다시 읽지 않는다")

        try FileManager.default.removeItem(at: setup.folder.file("b.png"))
        await setup.index()
        #expect(try await setup.names("환불") == [])
    }

    /// 읽고 있는 동안에도 파일을 마구 만들고, 고치고, 이름을 바꾸고, 지운 뒤 색인이 폴더와 똑같은지 본다.
    @Test(arguments: 1...8) func followsWhateverHappensInTheFolder(seed: UInt64) async throws {
        let setup = try await Setup(), files = FileManager.default
        var dice = SplitMix(state: seed), number = 0
        func names() throws -> [String] { try files.contentsOfDirectory(atPath: setup.folder.url.path).sorted() }
        for _ in 0..<40 {
            for _ in 0..<Int.random(in: 1...6, using: &dice) {
                number += 1
                let one = try names().randomElement(using: &dice) ?? "0.png", two = try names().randomElement(using: &dice) ?? "0.png"
                let new = setup.folder.file("새 \(number).png"), text = Data("내용\(number)".utf8)
                switch try names().isEmpty ? 0 : Int.random(in: 0..<8, using: &dice) {
                case 0, 1: try text.write(to: setup.folder.file("\(Int.random(in: 0..<20, using: &dice)).png"), options: .atomic)
                case 2: try text.write(to: setup.folder.file(one))
                case 3, 4: try files.moveItem(at: setup.folder.file(one), to: new)
                case 5: try files.copyItem(at: setup.folder.file(one), to: new)
                case 6 where one != two: _ = try files.replaceItemAt(setup.folder.file(one), withItemAt: setup.folder.file(two))
                default: try files.removeItem(at: setup.folder.file(one))
                }
                if Int.random(in: 0..<3, using: &dice) == 0 { await setup.indexer.scan() }
            }
            await setup.index()
            var indexed: [String: String] = [:], actual: [String: String] = [:]
            for shot in try await setup.library.search("", limit: 1_000).results.map(\.shot) { indexed[shot.url.lastPathComponent] = shot.lines.first?.text ?? "읽지 않음" }
            for name in try names() { actual[name] = try String(contentsOf: setup.folder.file(name), encoding: .utf8) }
            try #require(indexed == actual)
        }
    }

    @Test func oneBadImageDoesNotStopTheRest() async throws {
        let setup = try await Setup()
        try setup.write("a.png", "요금 안내")
        try setup.write("b.png", "죽음")
        try setup.write("c.png", "깨짐")
        try setup.write("d.png", "배송 조회")
        await setup.index()
        let counts = try await setup.library.counts()
        #expect(counts.read == 2 && counts.failed == 2 && counts.waiting == 0)
        let read = await setup.reader.read
        #expect(read.filter { $0 == "b.png" }.count == Library.maximumAttempts)
        #expect(read.filter { $0 == "c.png" }.count == 1)
    }

    /// Vision이 잠깐 모델을 불러오지 못할 때가 있다. 한 번 못 읽었다고 포기하면 그 이미지는 다시는 찾을 수 없다.
    @Test func triesAgainWhenReadingFailsForAMoment() async throws {
        let setup = try await Setup()
        try setup.write("a.png", "나중에 읽히는 글자")
        try setup.write("b.png", "못 읽음")
        await setup.index()
        #expect(try await setup.names("나중에") == ["a.png"])
        let counts = try await setup.library.counts()
        #expect(counts.read == 1 && counts.failed == 1 && counts.waiting == 0)
        #expect(await setup.reader.read.count == 2 * Library.maximumAttempts)
    }

    @Test func newestIsReadFirst() async throws {
        let setup = try await Setup()
        for (number, name) in ["1.png", "2.png", "3.png"].enumerated() {
            try setup.write(name, "글자")
            try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_000_000 + Double(number))], ofItemAtPath: setup.folder.file(name).path)
        }
        await setup.index()
        #expect(await setup.reader.read == ["3.png", "2.png", "1.png"])
    }

    @Test func noticesNewFilesWhileReading() async throws {
        let setup = try await Setup(delay: .milliseconds(100))
        for number in 0..<40 { try setup.write("\(number).png", "처음 \(number)") }
        await setup.indexer.watch()
        try await Task.sleep(for: .milliseconds(60))
        try setup.write("나중.png", "방금 찍은 것")
        #expect(try await setup.wait { try await setup.names("방금 찍은") == ["나중.png"] })
        await setup.indexer.waitUntilDone()
        let read = await setup.reader.read
        #expect(try #require(read.firstIndex(of: "나중.png")) < read.count - 1, "먼저 와 있던 것보다 새것을 먼저 읽는다")
        #expect(try await setup.library.counts().read == 41)
    }

    @Test func keepsTextWhenTheFolderCannotBeOpened() async throws {
        let setup = try await Setup()
        try setup.write("a.png", "요금 안내")
        await setup.index()
        let away = setup.folder.url.deletingLastPathComponent().appending(path: "away-\(UUID().uuidString)")
        try FileManager.default.moveItem(at: setup.folder.url, to: away)
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.status().unreachable.count == 1)
        try FileManager.default.moveItem(at: away, to: setup.folder.url)
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.reader.read.count == 1)
    }

    /// 읽는 도중에 외장 디스크를 뺀 경우. 남은 이미지를 포기로 적으면 다시 꽂아도 읽지 않는다.
    @Test func waitsWhenTheFolderDisappearsWhileReading() async throws {
        let setup = try await Setup(), place = setup.folder.url
        let away = place.deletingLastPathComponent().appending(path: "away-\(UUID().uuidString)")
        for number in 0..<6 { try setup.write("\(number).png", "글자 \(number)") }
        await setup.reader.before(3) { try? FileManager.default.moveItem(at: place, to: away) }
        await setup.index()
        var counts = try await setup.library.counts()
        #expect(counts.read == 2 && counts.waiting == 4 && counts.failed == 0)
        #expect(await setup.status().unreachable.count == 1)
        try FileManager.default.moveItem(at: away, to: place)
        await setup.index()
        counts = try await setup.library.counts()
        #expect(counts.read == 6)
    }

    /// 새 스크린샷의 이름을 바로 바꿔 주는 프로그램은 이 앱과 같은 신호에 움직인다. 열려는 순간에 옛 이름이 없어진다.
    @Test func findsAFileThatWasRenamedJustBeforeItWasOpened() async throws {
        let setup = try await Setup(), old = setup.folder.file("a.png"), new = setup.folder.file("새 이름.png")
        try setup.write("a.png", "요금 안내")
        await setup.reader.before(1) { try? FileManager.default.moveItem(at: old, to: new) }
        await setup.index()
        #expect(try await setup.names("요금") == ["새 이름.png"])
        #expect(await setup.reader.read == ["a.png", "새 이름.png"])
    }

    /// 외장 디스크나 네트워크 폴더가 대답하지 않아도 다른 폴더의 새 스크린샷은 찾는다. 대답이 오면 그 폴더도 읽는다.
    @Test func doesNotWaitForASilentDisk() async throws {
        let silent = try TemporaryFolder(), gate = DispatchSemaphore(value: 0), scans = Mutex(0)
        let name = silent.url.lastPathComponent
        let scanner = FolderScanner { if $0.contains(name) { scans.withLock { $0 += 1 }; gate.wait(); gate.signal() } }
        let setup = try await Setup(scanner: scanner, patience: .milliseconds(50))
        // 대답하지 않는 폴더를 먼저 훑게 한다.
        try await setup.library.removeFolder(try await setup.library.folders()[0].id)
        let folder = try await setup.library.addFolder(silent.url, includingEveryImage: true)
        try await setup.library.addFolder(setup.folder.url, includingEveryImage: true)
        try setup.write("a.png", "요금 안내")
        try Data("배송 조회".utf8).write(to: silent.file("b.png"))
        for _ in 0..<3 { await setup.indexer.watch(); await setup.indexer.waitUntilDone() }
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.status().unreachable == [folder.id])
        #expect(scans.withLock { $0 } == 1, "창을 열 때마다 멈춘 스레드가 늘지 않는다")

        gate.signal()
        try #require(await setup.wait { try await setup.names("배송") == ["b.png"] }, "부르지 않아도 읽는다")
        await setup.indexer.waitUntilDone()
        #expect(await setup.status().unreachable.isEmpty)
        try Data("환불 규정".utf8).write(to: silent.file("c.png"))
        #expect(try await setup.wait { try await setup.names("환불") == ["c.png"] }, "감시도 걸려 있다")
    }

    /// 읽는 도중에 디스크가 멈췄으면, 그 폴더의 남은 이미지까지 한 장씩 기다리지 않는다. 대답하면 이어서 읽는다.
    @Test func leavesAFolderWhoseDiskStoppedWhileReading() async throws {
        let gate = DispatchSemaphore(value: 0), isSilent = Mutex(false)
        let setup = try await Setup(scanner: FolderScanner { _ in if isSilent.withLock({ $0 }) { gate.wait() } }, patience: .milliseconds(50))
        for number in 0..<4 { try setup.write("\(number).png", "처음에 멈춤 \(number)") }
        await setup.reader.before(1) { isSilent.withLock { $0 = true } }
        for _ in 0..<3 { await setup.index() }
        #expect(await setup.reader.read.count == 1)
        #expect(await setup.status().unreachable.count == 1)

        isSilent.withLock { $0 = false }
        gate.signal()
        #expect(try await setup.wait { try await setup.library.counts().read == 4 })
    }

    /// 뺀 폴더의 번호는 다음에 더한 폴더가 물려받는다. 멈춘 디스크까지 물려받으면 안 된다.
    @Test func aNewFolderDoesNotInheritASilentDisk() async throws {
        let gate = DispatchSemaphore(value: 0), other = try TemporaryFolder()
        let setup = try await Setup(scanner: FolderScanner { if $0.hasSuffix("a.png") { gate.wait() } }, patience: .milliseconds(50))
        let id = try await setup.library.folders()[0].id
        try setup.write("a.png", "멈춤")
        await setup.index()
        try await setup.library.removeFolder(id)
        try #require(try await setup.library.addFolder(other.url, includingEveryImage: true).id == id)
        try Data("요금 안내".utf8).write(to: other.file("b.png"))
        await setup.index()
        #expect(try await setup.names("요금") == ["b.png"])
        #expect(await setup.status().unreachable.isEmpty)
        gate.signal()
    }

    /// 목록을 받는 데 늘 오래 걸리는 폴더. 읽히지 않는 이미지는 세 번 만에 포기하고 나머지를 읽는다.
    @Test func givesUpOnABadImageInASlowFolder() async throws {
        let setup = try await Setup(scanner: FolderScanner { if !$0.hasSuffix(".png") { usleep(80_000) } }, patience: .milliseconds(20))
        try setup.write("a.png", "요금 안내")
        try setup.write("b.png", "멈춤")
        await setup.index()
        #expect(try await setup.wait { try await setup.names("요금") == ["a.png"] })
        #expect(await setup.reader.read.count { $0 == "b.png" } == Library.maximumAttempts)
    }

    /// 훑는 동안 온 신호를 잊으면, 그때 생긴 파일을 다음에 창을 열 때까지 찾지 못한다.
    @Test func looksOnceMoreWhenAskedDuringASlowLook() async throws {
        let scans = Mutex(0)
        let setup = try await Setup(scanner: FolderScanner { _ in scans.withLock { $0 += 1 }; usleep(100_000) }, patience: .milliseconds(20))
        await setup.indexer.scan()
        try #require(await setup.wait { scans.withLock { $0 } == 1 })
        for _ in 0..<3 { await setup.indexer.watch() }
        try #require(await setup.wait { scans.withLock { $0 } == 2 })
        await setup.index()
        try setup.write("a.png", "요금 안내")
        #expect(try await setup.wait { try await setup.names("요금") == ["a.png"] }, "감시도 걸려 있다")
    }

    /// 늘 오래 걸리는 폴더가 둘이면, 하나가 대답할 때마다 다른 하나를 다시 훑으며 끝나지 않을 수 있다.
    @Test func twoSlowFoldersDoNotKeepItScanning() async throws {
        let scans = Mutex(0), other = try TemporaryFolder()
        let setup = try await Setup(scanner: FolderScanner { _ in scans.withLock { $0 += 1 }; usleep(60_000) }, patience: .milliseconds(20))
        try await setup.library.addFolder(other.url, includingEveryImage: true)
        try setup.write("a.png", "요금 안내")
        try Data("요금 인상".utf8).write(to: other.file("b.png"))
        await setup.index()
        try #require(await setup.wait { try await setup.names("요금") == ["a.png", "b.png"] })
        let before = scans.withLock { $0 }
        try await Task.sleep(for: .milliseconds(600))
        #expect(scans.withLock { $0 } <= before + 1)
    }

    /// 훑는 사이에 디스크가 빠지거나 네트워크가 끊기면, 목록에는 나온 파일을 볼 수 없다. 지워진 것으로 알면 읽어 둔 글자를 버린다.
    @Test func keepsTextOfFilesItCannotSee() async throws {
        let setup = try await Setup()
        for name in ["a.png", "b.png"] { try setup.write(name, "요금 안내") }
        await setup.index()
        // 이렇게 막은 파일도 목록에는 나온다.
        try Process.run(URL(filePath: "/bin/chmod"), arguments: ["+a", "everyone deny readattr", setup.folder.file("a.png").path]).waitUntilExit()
        try FileManager.default.removeItem(at: setup.folder.file("b.png"))
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])
    }

    /// 디스크를 폴더 자리에 바로 붙여 쓰다가 떼면 빈 폴더가 남는다. 이미지를 모두 지운 것과는 다르다.
    @Test func keepsTextWhenOnlyTheEmptyMountPointIsLeft() async throws {
        let store = try TemporaryFolder(), file = store.file("library.sqlite")
        let setup = try await Setup(library: try Library(at: file)), id = try await setup.library.folders()[0].id
        try setup.write("a.png", "요금 안내")
        await setup.index()
        // 전에 만든 색인에는 어느 디스크였는지가 없다. 이미지를 한 번 보면 적는다.
        try Database(path: file.path).execute("DELETE FROM disk")
        await setup.index()
        #expect(try await setup.library.folders()[0].disk == FolderScanner.disk(of: setup.folder.url.path))
        try Database(path: file.path).execute("UPDATE disk SET path = '/Volumes/빠진 디스크'")
        try FileManager.default.removeItem(at: setup.folder.file("a.png"))
        try setup.write("디스크가 없을 때 저장한 것.png", "배송 조회")
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.status().unreachable == [id])

        // 폴더를 다시 고르면 지금 있는 것을 따른다.
        try await setup.library.moveFolder(id, to: setup.folder.url)
        await setup.index()
        #expect(try await setup.names("요금").isEmpty)
        #expect(try await setup.names("배송") == ["디스크가 없을 때 저장한 것.png"])
        try FileManager.default.removeItem(at: setup.folder.file("디스크가 없을 때 저장한 것.png"))
        await setup.index()
        #expect(try await setup.library.counts().total == 0, "디스크가 그대로인데 비었으면 지운 것이다")
    }

    /// 볼 수 없는 폴더에는 훑을 때마다 감시를 새로 건다. 그것이 다시 신호가 되면 쉬지 않고 훑는다.
    @Test func doesNotScanInCircles() async throws {
        let scans = Mutex(0), setup = try await Setup(scanner: FolderScanner { _ in scans.withLock { $0 += 1 } })
        try setup.write("a.png", "요금 안내")
        #expect(chmod(setup.folder.url.path, 0) == 0)
        defer { chmod(setup.folder.url.path, 0o700) }
        await setup.indexer.watch()
        try await Task.sleep(for: .seconds(1))
        await setup.indexer.waitUntilDone()
        #expect(await setup.status().unreachable.count == 1)
        #expect(scans.withLock { $0 } < 5)
    }

    /// 앱을 켠 뒤에 꽂은 외장 디스크. 상위 폴더까지 없던 곳은 생겨도 신호가 오지 않는다.
    @Test func watchesAFolderThatAppearsLater() async throws {
        let setup = try await Setup(), files = FileManager.default
        let folder = setup.folder.file("디스크/사진/스크린샷")
        try await setup.library.addFolder(folder, includingEveryImage: true)
        await setup.indexer.watch()
        await setup.indexer.waitUntilDone()
        #expect(await setup.status().unreachable.count == 1)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("요금 안내".utf8).write(to: folder.appending(path: "a.png"))
        await setup.indexer.watch()
        #expect(try await setup.wait { try await setup.names("요금") == ["a.png"] })
        try Data("배송 조회".utf8).write(to: folder.appending(path: "b.png"))
        #expect(try await setup.wait { try await setup.names("배송") == ["b.png"] }, "이제는 신호가 온다")
        #expect(await setup.status().unreachable.isEmpty)
    }

    @Test func watchesTheNewPlaceOfAMovedFolder() async throws {
        let setup = try await Setup(), files = FileManager.default
        let parent = try TemporaryFolder(), place = parent.file("옮긴 곳")
        try setup.write("a.png", "요금 안내")
        await setup.indexer.watch()
        #expect(try await setup.wait { try await setup.names("요금") == ["a.png"] })
        try files.moveItem(at: setup.folder.url, to: place)
        try await setup.library.moveFolder(try await setup.library.folders()[0].id, to: place)
        await setup.indexer.watch()
        await setup.indexer.waitUntilDone()
        try Data("배송 조회".utf8).write(to: place.appending(path: "b.png"))
        #expect(try await setup.wait { try await setup.names("배송") == ["b.png"] })
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.reader.read == ["a.png", "b.png"], "전에 읽은 것은 다시 읽지 않는다")
    }

    @Test func tellsWhenOnlyANameChanged() async throws {
        let setup = try await Setup()
        try setup.write("a.png", "요금 안내")
        await setup.index()
        let before = await setup.status()
        await setup.index()
        #expect(await setup.status().changes == before.changes, "바뀐 것이 없으면 알리지 않는다")
        try FileManager.default.moveItem(at: setup.folder.file("a.png"), to: setup.folder.file("b.png"))
        await setup.index()
        let after = await setup.status()
        #expect(after.changes > before.changes && after.counts == before.counts)
    }

    /// 읽을 권한이 없는 폴더. 비었다고 보면 색인이 모두 지워진다. 목록은 보이는데 파일은 볼 수 없는 권한(0o600)도 있다.
    @Test(arguments: [0o000, 0o600]) func keepsTextWhenTheFolderMayNotBeRead(_ permission: Int) async throws {
        let setup = try await Setup()
        try setup.write("a.png", "요금 안내")
        await setup.index()
        #expect(chmod(setup.folder.url.path, mode_t(permission)) == 0)
        await setup.index()
        chmod(setup.folder.url.path, 0o700)
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(try await setup.library.counts().read == 1)
    }

    /// 색인에 쓸 수 없는 것을 폴더나 이미지 탓으로 돌리지 않는다. 쓸 수 있게 되면 이어서 읽는다.
    @Test func saysWhenTheIndexCannotBeWritten() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        let setup = try await Setup(library: try Library(at: file, waiting: 50))
        try setup.write("a.png", "요금 안내")
        let other = try Database(path: file.path(percentEncoded: false))
        try other.execute("BEGIN IMMEDIATE")
        await setup.index()
        let status = await setup.status()
        #expect(status.trouble != nil && status.trouble != .reader && status.unreachable.isEmpty)
        try other.execute("ROLLBACK")
        await setup.index()
        #expect(try await setup.names("요금") == ["a.png"])
        #expect(await setup.status().trouble == nil)
    }

    /// 이미지 탓이 아니면 포기로 적지 않는다. 적으면 권한을 다시 주거나 앱을 고쳐도 읽지 않는다.
    @Test(arguments: [.notPermitted, .crashed, .unreadable(.couldNotRecognize)] as [Worker.Failure]) func doesNotBlameTheImage(_ trouble: Worker.Failure) async throws {
        let setup = try await Setup()
        for number in 0..<5 { try setup.write("\(number).png", "보통 글자") }
        await setup.reader.setTrouble(trouble)
        for _ in 0..<4 { await setup.index() }
        var counts = try await setup.library.counts()
        #expect(counts.waiting == 5 && counts.failed == 0)
        #expect(await setup.reader.read.count == 4, "한 번 훑을 때마다 한 장만 해 보고 멈춘다")
        let status = await setup.status()
        #expect(trouble == .notPermitted ? status.unreachable.count == 1 : status.trouble == .reader)

        await setup.reader.setTrouble(nil)
        try setup.write("0.png", "못 읽음")
        await setup.index()
        counts = try await setup.library.counts()
        #expect(counts.read == 4 && counts.failed == 1, "글자 읽기가 되는데도 못 읽는 것은 그 이미지 탓이다")
    }

    @Test func restsWhenThereIsNothingToRead() async throws {
        let setup = try await Setup()
        await setup.index()
        #expect(try await setup.wait { await setup.reader.rests == 1 })
    }
}

@Suite struct NewScreenshotTests {
    /// 감시하는 폴더에 새 이미지가 생기면 3초 안에 검색된다. 글자 읽기 프로세스를 켜는 시간까지 넣어서 잰다.
    @Test func isSearchableWithinThreeSeconds() async throws {
        let folder = try TemporaryFolder(), library = try Library(at: nil)
        try await library.addFolder(folder.url)
        let tool = Bundle(for: TemporaryFolder.self).bundleURL.deletingLastPathComponent().appending(path: "shotsearch")
        let indexer = Indexer(library: library, reader: Worker(executable: tool))
        await indexer.watch()
        await indexer.waitUntilDone()
        let sample = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../eval/images/img-074.png").standardizedFileURL
        try await Task.sleep(for: .milliseconds(500))
        let start = ContinuousClock.now
        try FileManager.default.copyItem(at: sample, to: folder.file("스크린샷 2026-12-22 오후 9.00.00.png"))
        while try await library.search("공복 혈당").results.isEmpty, ContinuousClock.now - start < .seconds(40) { try await Task.sleep(for: .milliseconds(20)) }
        let elapsed = ContinuousClock.now - start
        print("새 스크린샷이 검색되기까지 \(elapsed)")
        // 다른 일로 바쁜 맥에서는 글자 읽기 프로세스를 켜는 데만 10초가 넘게 걸린다. 그때는 끝내 검색되는지만 본다.
        var load = 0.0
        getloadavg(&load, 1)
        #expect(elapsed < .seconds(load < Double(ProcessInfo.processInfo.activeProcessorCount) ? 3 : 40))
    }
}

@Suite struct WatcherTests {
    /// 하위 폴더에서 빌드가 돌아도 폴더를 계속 훑지 않는다.
    @Test func ignoresWhatHappensInSubfolders() async throws {
        final class Counter: @unchecked Sendable { let lock = NSLock(); var value = 0; func add() { lock.withLock { value += 1 } }; var now: Int { lock.withLock { value } } }
        let place = try TemporaryFolder(), counter = Counter()
        let below = place.file("작업")
        try FileManager.default.createDirectory(at: below, withIntermediateDirectories: true)
        try await Task.sleep(for: .milliseconds(400))
        let watcher = FolderWatcher(path: place.url.path) { counter.add() }
        #expect(watcher != nil)
        try await Task.sleep(for: .milliseconds(500))
        let before = counter.now
        for number in 0..<10 { try Data("기록".utf8).write(to: below.appending(path: "\(number).log")); try await Task.sleep(for: .milliseconds(60)) }
        try await Task.sleep(for: .milliseconds(500))
        #expect(counter.now == before)
        try Data("새 파일".utf8).write(to: place.file("새 파일.png"))
        for _ in 0..<100 where counter.now == before { try await Task.sleep(for: .milliseconds(20)) }
        #expect(counter.now > before)
        withExtendedLifetime(watcher) {}
    }
}

@Suite struct ScannerTests {
    @Test func picksOnlyScreenshots() async throws {
        let place = try TemporaryFolder()
        for name in ["스크린샷 1.png", "Screenshot 2.png", "여행.png", "표시.png", ".숨김.png", "스크린샷 메모.txt", "스크린샷 빈 것.png", "SCR-20260212-illj.png"] {
            try Data(name.contains("빈 것") ? "" : "x").write(to: place.file(name))
        }
        try Data("x").write(to: place.file("스크린샷 자모.png".decomposedStringWithCanonicalMapping))
        #expect(setxattr(place.file("표시.png").path, "com.apple.metadata:kMDItemIsScreenCapture", "1", 1, 0, 0) == 0)
        try FileManager.default.createDirectory(at: place.file("스크린샷 폴더.png"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: place.file("스크린샷 링크.png"), withDestinationURL: URL(filePath: "/etc/hosts"))
        // 표시가 떨어진 스크린샷은 파일 안의 설명으로 알아본다.
        let sample = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../eval/images/img-001.png").standardizedFileURL
        try FileManager.default.copyItem(at: sample, to: place.file("IMG_0001.PNG"))

        let library = try Library(at: nil)
        let scanner = FolderScanner()
        func names(_ every: Bool) async throws -> Set<String> {
            Set(try scanner.scan(try await library.addFolder(place.url, includingEveryImage: every)).list.map { $0.path.precomposedStringWithCanonicalMapping })
        }
        #expect(try await names(false) == ["스크린샷 1.png", "Screenshot 2.png", "표시.png", "스크린샷 자모.png", "IMG_0001.PNG", "SCR-20260212-illj.png"])
        #expect(try await names(true) == ["스크린샷 1.png", "Screenshot 2.png", "표시.png", "스크린샷 자모.png", "IMG_0001.PNG", "SCR-20260212-illj.png", "여행.png"])
        let count = try scanner.count(in: place.url.path)
        #expect(count.screenshots == 6 && count.images == 7)
    }

    /// 이름으로 알 수 없는 스크린샷을 iCloud가 내려보내면 열어 볼 수 없게 된다. 그렇다고 목록에서 빼면 읽어 둔 글자가 지워진다.
    @Test func keepsKnownFilesThatMovedToTheCloud() async throws {
        func stamp(_ path: String, _ file: Int64, cloud: Bool) -> FileStamp { FileStamp(path: path, file: file, size: 10, modified: 1, taken: 1, isOnlyInCloud: cloud) }
        let library = try Library(at: nil), folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("IMG_0074.PNG", 1, cloud: false), stamp("IMG_0075.PNG", 2, cloud: false)])
        while let job = try await library.nextJob() {
            try await library.save(Reading(width: 1, height: 1, lines: [TextLine(text: "요금 안내", box: Box(x: 0, y: 0, width: 1, height: 1))]), for: job)
        }
        let scanner = FolderScanner()
        // 하나는 이름이 바뀌었고, 하나는 파일 번호가 바뀌었고, 하나는 처음 보는 파일이다.
        let images = [stamp("새 이름.PNG", 1, cloud: true), stamp("IMG_0075.PNG", 9, cloud: true), stamp("여행.PNG", 3, cloud: true)]
        let kept = scanner.screenshots(among: images, in: "/가짜", known: try await library.files(in: folder))
        #expect(kept.map(\.path) == ["새 이름.PNG", "IMG_0075.PNG"])
        try await library.reconcile(folder: folder, with: kept)
        #expect(Set(try await library.search("요금").results.map(\.shot.url.lastPathComponent)) == ["새 이름.PNG", "IMG_0075.PNG"])
        #expect(try await library.counts().read == 2)
    }

    /// 훑는 사이에 디스크가 빠지면 파일을 열어 볼 수 없다. 스크린샷이 아니라고 적어 두면, 다시 꽂아도 앱을 껐다 켤 때까지 빠진다.
    @Test func doesNotJudgeWhatItCannotOpen() async throws {
        let place = try TemporaryFolder(), library = try Library(at: nil), files = FileManager.default
        let sample = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../eval/images/img-001.png").standardizedFileURL
        let screenshots: Set = ["IMG_0001.PNG", "IMG_0002.PNG"]
        for name in screenshots { try files.copyItem(at: sample, to: place.file(name)) }
        try Data("x").write(to: place.file("여행.PNG"))
        func setReadable(_ readable: Bool) throws { for name in try files.contentsOfDirectory(atPath: place.url.path) { chmod(place.file(name).path, readable ? 0o600 : 0) } }
        func names(_ stamps: [FileStamp]) -> Set<String> { Set(stamps.map { $0.path.precomposedStringWithCanonicalMapping }) }

        var folder = try await library.addFolder(place.url)
        var scanner = FolderScanner()
        let known = try FolderScanner().scan(folder).list
        #expect(names(known) == screenshots)
        try setReadable(false)
        #expect(names(try scanner.scan(folder, known: known).list) == screenshots, "알던 것은 그대로 둔다")
        #expect(try scanner.scan(folder).list.isEmpty, "모르던 것은 아직 넣지 않는다")
        try setReadable(true)
        #expect(names(try scanner.scan(folder).list) == screenshots, "열 수 있게 되면 다시 본다")

        // 모든 이미지를 넣다가 스크린샷만으로 바꾸면, 목록에 있다고 해서 스크린샷인 것은 아니다.
        folder = try await library.addFolder(place.url, includingEveryImage: true)
        scanner = FolderScanner()
        let everything = try scanner.scan(folder).list
        #expect(names(everything) == screenshots.union(["여행.PNG"]))
        try setReadable(false)
        #expect(try scanner.scan(try await library.addFolder(place.url), known: everything).list.isEmpty)
        try setReadable(true)
    }
}

private extension Data {
    init(_ text: String) { self = Data(text.utf8) }
}
