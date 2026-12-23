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
    private var looks: [Int64: Look] = [:]
    /// 읽는 데 너무 오래 걸린 이미지. 이미지 탓인지 디스크 탓인지는 다음에 훑을 때 안다.
    private var suspects: [Int64: Library.Job] = [:]
    private var isWatching = false
    private var watchers: [Int64: (path: String, watcher: FolderWatcher)] = [:]
    private var status = Status()
    private var needsScan = false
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
    public func watch() async throws {
        isWatching = true
        let folders = try await library.folders()
        watchers = watchers.filter { id, old in folders.contains { $0.id == id && $0.path == old.path } }
        scan()
    }

    /// 폴더를 다시 훑는다. 이미 읽는 중이면 지금 이미지를 마친 뒤에 훑는다.
    public func scan() {
        needsScan = true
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
            if needsScan {
                needsScan = false
                await scanFolders()
            }
            if let job = await nextJob() {
                status.isReading = true
                await read(job)
                status.changes += 1
                await publish()
            } else if !needsScan {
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

    private func scanFolders() async {
        let missing = status.unreachable
        status.trouble = nil
        status.unreachable = []
        do {
            let folders = try await library.folders()
            looks = looks.filter { id, _ in folders.contains { $0.id == id } }
            for folder in folders {
                // 다시 나타난 폴더에는 감시도 다시 건다.
                let needsWatcher = isWatching && (watchers[folder.id] == nil || missing.contains(folder.id))
                let suspect = suspects.removeValue(forKey: folder.id)
                guard let (files, disk) = await files(in: folder, known: try await library.files(in: folder.id), suspect: suspect?.url, needsWatcher) else {
                    status.unreachable.insert(folder.id)
                    if let suspect { try await library.putBack(suspect) }
                    continue
                }
                if try await library.reconcile(folder: folder.id, with: files, on: disk) { status.changes += 1 }
            }
        } catch {
            status.trouble = .library(error.localizedDescription)
        }
        await publish()
    }

    /// 폴더 하나를 훑는 일. 외장 디스크나 네트워크 폴더가 대답하지 않으면 언제 끝날지 모르므로, 이 액터가 아닌 스레드에서 한다.
    private struct Look {
        typealias Files = (list: [FileStamp], disk: String?)
        let folder: Folder
        var files: Result<Files, any Error>?
        var waiting: CheckedContinuation<Void, Never>?
    }
    private static let queue = DispatchQueue(label: "screenshot-search.scan", qos: .userInitiated, attributes: .concurrent)

    /// 폴더를 열 수 없거나 너무 오래 걸리면 nil. 오래 걸린 것은 끝나는 대로 다시 불러서 그때 받은 것을 준다.
    private func files(in folder: Folder, known: [FileStamp], suspect: URL?, _ needsWatcher: Bool) async -> Look.Files? {
        if looks[folder.id]?.folder != folder {
            looks[folder.id] = Look(folder: folder)
            let scanner = scanner, changed: @Sendable () -> Void = { [weak self] in Task { await self?.scan() } }
            Self.queue.async {
                // 감시부터 건다. 훑은 뒤에 걸면 그 사이에 생긴 파일을 놓친다.
                let watcher = needsWatcher ? FolderWatcher(path: folder.path, changed: changed) : nil
                // 파일 목록은 외워 둔 것으로 나올 수 있다. 디스크가 멈췄는지는 내용을 읽어 봐야 안다.
                if let suspect { FolderScanner.readThrough(suspect) }
                let disk = FolderScanner.disk(of: folder.path), files = Result { (list: try scanner.scan(folder, known: known), disk: disk) }
                Task { await self.took(files, watcher, from: folder) }
            }
            let limit = Task { try await Task.sleep(for: patience); stopWaiting(for: folder) }
            await withCheckedContinuation { looks[folder.id]?.waiting = $0 }
            limit.cancel()
        }
        guard let files = looks[folder.id]?.files else { return nil }
        looks[folder.id] = nil
        return try? files.get()
    }

    private func took(_ files: Result<Look.Files, any Error>, _ watcher: FolderWatcher?, from folder: Folder) {
        // 기다리는 동안 폴더를 옮겼거나 설정을 바꿨으면 버린다.
        guard looks[folder.id]?.folder == folder else { return }
        if let watcher { watchers[folder.id] = (folder.path, watcher) }
        looks[folder.id]?.files = files
        if looks[folder.id]?.waiting == nil { scan() } else { stopWaiting(for: folder) }
    }

    private func stopWaiting(for folder: Folder) {
        looks[folder.id]?.waiting?.resume()
        looks[folder.id]?.waiting = nil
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
            needsScan = true
        } catch Worker.Failure.notPermitted {
            // 이미지마다 포기로 적으면 권한을 다시 줘도 읽지 않게 된다. 이 폴더만 건너뛴다.
            status.unreachable.insert(job.folder)
            try? await library.putBack(job)
        } catch {
            // 글자를 못 찾았거나, 프로세스가 죽었거나, 너무 오래 걸렸다. 다른 이미지도 모두 못 읽는 상태인지 본다.
            // 아니면 횟수를 센 채로 두고 다시 해 본다. 잠깐 안 된 것일 수 있다.
            guard await reader.isWorking() else { return await stop(at: job) }
            if case Worker.Failure.tookTooLong = error { suspects[job.folder] = job; needsScan = true }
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
