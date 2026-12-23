import Foundation

/// 폴더를 지켜보며 새 스크린샷을 읽어 라이브러리에 넣는다. 한 번에 한 장씩, 최근 것부터 읽는다.
public actor Indexer {
    /// 이미지 탓도 폴더 탓도 아닌 문제. 읽기를 멈추고, 다음에 폴더를 훑을 때 다시 해 본다.
    public enum Trouble: Sendable, Equatable {
        /// 글자 읽기 프로세스를 켤 수 없다.
        case reader
        /// 색인에 쓸 수 없다. 디스크가 꽉 찼거나 파일이 깨졌다.
        case library(String)
    }

    public struct Status: Sendable, Equatable {
        public var counts = LibraryCounts()
        /// 검색 결과가 달라질 만한 일이 있을 때마다 늘어난다. 이름만 바뀌면 장수는 그대로라서 따로 센다.
        public var changes = 0
        public var isReading = false
        /// 지금 열 수 없는 폴더. 외장 디스크가 빠졌거나 권한이 없을 때다. 전에 읽은 글자는 그대로 둔다.
        public var unreachable: Set<Int64> = []
        public var trouble: Trouble?
        /// 요즘 한 장을 읽는 데 걸린 시간. 남은 시간을 어림할 때 쓴다.
        public var secondsPerImage: Double?
        public init() {}
    }

    /// 상태가 바뀔 때마다 최신 것 하나를 준다.
    public nonisolated let updates: AsyncStream<Status>
    private let report: AsyncStream<Status>.Continuation
    private let library: Library
    private let reader: any ImageReader
    private let scanner: FolderScanner
    /// 훑어야 하는 폴더. 앞서 훑던 것이 아직 대답하지 않았으면, 대답한 뒤에 한 번 더 훑는다.
    private var due: Set<Int64> = []
    private var looks: [Int64: Look] = [:]
    /// 읽던 파일이 대답할 때까지 건너뛰는 폴더. 뺀 폴더의 번호는 다음에 더한 폴더가 물려받을 수 있어서 자리로 적는다.
    private var silent: Set<String> = []
    private var isWatching = false
    private var watchers: [Int64: (path: String, watcher: FolderWatcher)] = [:]
    private var status = Status()
    private var needsScan = false
    /// 폴더를 볼 일이 생겼다. 훑으라는 말이 있었거나, 늦은 대답이 왔다.
    private var hasNews = false
    private var work: Task<Void, Never>?
    private var resting: Task<Void, Never>?
    private let restAfter: Duration, patience: Duration

    /// 폴더를 훑는 데 `patience`보다 오래 걸리면 다른 폴더부터 본다.
    public init(library: Library, reader: any ImageReader, scanner: FolderScanner = FolderScanner(), restAfter: Duration = .seconds(60), patience: Duration = .seconds(3)) {
        self.library = library
        self.reader = reader
        self.scanner = scanner
        self.restAfter = restAfter
        self.patience = patience
        (updates, report) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    }

    /// 폴더 목록이 바뀌었을 때, 그리고 창을 열거나 디스크를 꽂았을 때처럼 신호 없이 바뀐 것이 있을 만할 때 부른다.
    public func watch() {
        isWatching = true
        scan()
    }

    /// 폴더를 다시 훑는다. 이미 읽는 중이면 지금 이미지를 마친 뒤에 훑는다.
    public func scan() {
        needsScan = true
        wake()
    }

    /// 이 폴더만 다시 훑는다. 새 스크린샷 한 장 때문에 잠든 외장 디스크까지 깨우고 기다릴 일은 없다.
    private func scan(_ folder: Int64) {
        due.insert(folder)
        wake()
    }

    private func wake() {
        hasNews = true
        guard work == nil else { return }
        resting?.cancel()
        work = Task { await self.workUntilDone() }
    }

    /// 고르려는 폴더에 스크린샷과 이미지가 몇 장 있는지.
    public nonisolated func count(in path: String) async throws -> (screenshots: Int, images: Int) {
        try await withCheckedThrowingContinuation { done in Self.queue.async { done.resume(with: Result { try self.scanner.count(in: path) }) } }
    }

    public func waitUntilDone() async { while let work { await work.value } }

    private func workUntilDone() async {
        while true {
            if hasNews {
                hasNews = false
                await scanFolders()
            }
            if let job = await nextJob() {
                status.isReading = true
                await read(job)
                status.changes += 1
                await publish()
            } else if !hasNews {
                break
            }
        }
        // 여기부터 끝까지 기다림이 없어서, 그 사이에 온 신호를 놓치지 않는다.
        work = nil
        status.isReading = false
        report.yield(status)
        resting = Task { [reader, restAfter] in
            try? await Task.sleep(for: restAfter)
            if !Task.isCancelled { await reader.rest() }
        }
    }

    /// 훑어야 하는 폴더를 훑고, 늦은 대답을 받는다. 늦은 대답이 올 때마다 모두 훑으면, 늘 늦는 폴더가 둘일 때 서로를 부르며 끝없이 훑는다.
    private func scanFolders() async {
        status.trouble = nil
        do {
            let folders = try await library.folders()
            // 뺀 폴더와 옮긴 폴더의 것을 버린다.
            looks = looks.filter { id, _ in folders.contains { $0.id == id } }
            watchers = watchers.filter { id, old in folders.contains { $0.id == id && $0.path == old.path } }
            status.unreachable.formIntersection(folders.map(\.id))
            if needsScan { needsScan = false; due = Set(folders.map(\.id)) }
            for folder in folders where due.contains(folder.id) || looks[folder.id]?.files != nil {
                guard !silent.contains(folder.path), let (files, disk) = try await files(in: folder) else {
                    status.unreachable.insert(folder.id)
                    continue
                }
                status.unreachable.remove(folder.id)
                if try await library.reconcile(folder: folder.id, with: files, on: disk) { status.changes += 1 }
            }
        } catch {
            status.trouble = .library(error.localizedDescription)
        }
        await publish()
    }

    /// 디스크를 만지는 일은 다른 스레드에서 한다. 외장 디스크나 네트워크 폴더가 대답하지 않으면 언제 끝날지 모른다.
    /// `patience`까지만 기다리고, 그 뒤에 끝난 것은 `late`에 넘긴다.
    private func inTime<Answer: Sendable>(_ patience: Duration, _ work: @escaping @Sendable () -> Answer, late: @escaping @Sendable (Answer) async -> Void) async -> Answer? {
        let (answers, report) = AsyncStream.makeStream(of: Answer?.self)
        Self.queue.async { report.yield(work()) }
        let limit = Task { try await Task.sleep(for: patience); report.yield(nil) }
        for await answer in answers {
            limit.cancel()
            if let answer { return answer }
            break
        }
        Task { for await case let answer? in answers { return await late(answer) } }
        return nil
    }
    private static let queue = DispatchQueue(label: "screenshot-search.scan", qos: .userInitiated, attributes: .concurrent)

    /// 훑고 있거나, 늦게 와서 아직 쓰지 않은 폴더.
    private struct Look {
        let folder: Folder
        var files: Result<FolderScanner.Files, any Error>?
    }

    /// 폴더를 열 수 없거나 너무 오래 걸리면 nil. 오래 걸린 것은 끝나는 대로 다시 불러서 그때 받은 것을 준다.
    private func files(in folder: Folder) async throws -> FolderScanner.Files? {
        if let look = looks[folder.id], look.folder == folder {
            guard let files = look.files else { return nil }
            looks[folder.id] = nil
            // 이 목록을 만드는 사이에 또 훑으라는 말이 있었다. 그때 생긴 파일은 목록에 없을 수 있다.
            if due.contains(folder.id) { hasNews = true }
            return try? files.get()
        }
        let known = try await library.files(in: folder.id)
        // 다시 나타난 폴더에는 감시도 다시 건다.
        let wasMissing = status.unreachable.contains(folder.id), needsWatcher = isWatching && (watchers[folder.id] == nil || wasMissing)
        let scanner = scanner, changed: @Sendable () -> Void = { [weak self] in Task { await self?.scan(folder.id) } }
        due.remove(folder.id)
        looks[folder.id] = Look(folder: folder)
        // 열 수 없던 폴더는 이번에도 그럴 수 있으니 조금만 기다린다.
        let answer = await inTime(wasMissing ? patience / 10 : patience) {
            // 감시부터 건다. 훑은 뒤에 걸면 그 사이에 생긴 파일을 놓친다.
            let watcher = needsWatcher ? FolderWatcher(path: folder.path, changed: changed) : nil
            return (watcher, Result { try scanner.scan(folder, known: known) })
        } late: { [weak self] watcher, files in
            await self?.keep(files, watcher, from: folder)
        }
        guard let (watcher, files) = answer else { return nil }
        looks[folder.id] = nil
        if let watcher { watchers[folder.id] = (folder.path, watcher) }
        return try? files.get()
    }

    private func keep(_ files: Result<FolderScanner.Files, any Error>, _ watcher: FolderWatcher?, from folder: Folder) {
        // 기다리는 동안 폴더를 옮겼거나 설정을 바꿨으면 버린다.
        guard looks[folder.id]?.folder == folder else { return }
        if let watcher { watchers[folder.id] = (folder.path, watcher) }
        looks[folder.id]?.files = files
        wake()
    }

    /// 읽는 데 너무 오래 걸린 이미지. 이미지가 어려운 것인지 디스크가 멈춘 것인지, 파일을 끝까지 읽어 봐서 가린다. 목록은 디스크가 멈춰도
    /// 외워 둔 것으로 나올 수 있다. 멈췄으면 대답할 때까지 그 폴더를 건너뛴다. 남은 이미지마다 1분씩 기다리게 되기 때문이다.
    private func skipFolderIfSilent(_ job: Library.Job) async {
        silent.insert(job.place)
        let scanner = scanner
        let answer: Void? = await inTime(patience) { scanner.readThrough(job.url) } late: { [weak self] in await self?.hear(from: job) }
        if answer == nil { status.unreachable.insert(job.folder) } else { silent.remove(job.place) }
    }

    private func hear(from job: Library.Job) {
        silent.remove(job.place)
        scan(job.folder)
    }

    private func nextJob() async -> Library.Job? {
        guard status.trouble == nil else { return nil }
        do { return try await library.nextJob(skipping: status.unreachable) } catch {
            status.trouble = .library(error.localizedDescription)
            return nil
        }
    }

    private func read(_ job: Library.Job) async {
        // 맥이 잠든 시간은 세지 않는다.
        let start = SuspendingClock.now
        defer {
            let seconds = (SuspendingClock.now - start) / .seconds(1)
            status.secondsPerImage = status.secondsPerImage.map { $0 * 0.9 + seconds * 0.1 } ?? seconds
        }
        do {
            let reading = try await reader.read(job.url)
            do { try await library.save(reading, for: job) } catch {
                status.trouble = .library(error.localizedDescription)
                try? await library.putBack(job)
            }
        } catch Worker.Failure.unreadable(.notAnImage), Worker.Failure.unreadable(.tooLarge) {
            try? await library.giveUp(on: job)
        } catch Worker.Failure.unreadable(.couldNotOpen) {
            // 읽는 사이에 디스크를 뺐거나 파일을 옮겼을 수 있다. 그것까지 포기로 적으면 다시 꽂아도 읽지 않는다. 폴더부터 다시 본다.
            // 세어 둔 횟수는 그대로 둔다. 목록에는 있는데 열리지는 않는 이상한 디스크에서 끝없이 되풀이하지 않는다.
            scan(job.folder)
        } catch Worker.Failure.notPermitted {
            // 이미지마다 포기로 적으면 권한을 다시 줘도 읽지 않게 된다. 이 폴더만 건너뛴다.
            status.unreachable.insert(job.folder)
            try? await library.putBack(job)
        } catch {
            // 글자를 못 찾았거나, 프로세스가 죽었거나, 너무 오래 걸렸다. 다른 이미지도 모두 못 읽는 상태인지 본다.
            // 아니면 횟수를 센 채로 두고 다시 해 본다. 잠깐 안 된 것일 수 있다.
            guard await reader.isWorking() else { return await stop(at: job) }
            if case Worker.Failure.tookTooLong = error { await skipFolderIfSilent(job) }
        }
    }

    /// 글자 읽기가 아예 안 된다. 이미지마다 포기로 적지 않고 멈춘다.
    private func stop(at job: Library.Job) async {
        status.trouble = .reader
        try? await library.putBack(job)
    }

    private func publish() async {
        if let counts = try? await library.counts() { status.counts = counts }
        report.yield(status)
    }
}
