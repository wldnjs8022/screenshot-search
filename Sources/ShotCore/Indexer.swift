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
    private var scanner = FolderScanner()
    private var watchers: [Int64: (path: String, watcher: FolderWatcher)] = [:]
    private var status = Status()
    private var needsScan = false
    private var work: Task<Void, Never>?
    private var resting: Task<Void, Never>?
    private let restAfter: Duration

    public init(library: Library, reader: any ImageReader, restAfter: Duration = .seconds(60)) {
        self.library = library
        self.reader = reader
        self.restAfter = restAfter
        (updates, report) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    }

    /// 폴더 목록이 바뀌었을 때, 그리고 창을 열거나 디스크를 꽂았을 때처럼 신호 없이 바뀐 것이 있을 만할 때 부른다.
    public func watch() async throws {
        let folders = try await library.folders()
        // 없는 폴더에 걸어 둔 감시는 나중에 폴더가 생겨도 조용할 수 있어서 다시 건다.
        watchers = watchers.filter { id, old in folders.contains { $0.id == id && $0.path == old.path } && !status.unreachable.contains(id) }
        for folder in folders where watchers[folder.id] == nil {
            guard let watcher = FolderWatcher(path: folder.path, changed: { [weak self] in Task { await self?.scan() } }) else { continue }
            watchers[folder.id] = (folder.path, watcher)
        }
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
    public func count(in path: String) throws -> (screenshots: Int, images: Int) { try scanner.count(in: path) }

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
        status.trouble = nil
        status.unreachable = []
        do {
            for folder in try await library.folders() {
                let known = try await library.files(in: folder.id)
                guard let files = try? scanner.scan(folder, known: known) else { status.unreachable.insert(folder.id); continue }
                if try await library.reconcile(folder: folder.id, with: files) { status.changes += 1 }
            }
        } catch {
            status.trouble = .library(error.localizedDescription)
        }
        await publish()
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
        } catch Worker.Failure.unreadable(let problem) {
            // 읽는 사이에 디스크를 뺐거나 파일을 옮겼을 수 있다. 그것까지 포기로 적으면 다시 꽂아도 읽지 않는다. 폴더부터 다시 본다.
            // 세어 둔 횟수는 그대로 둔다. 목록에는 있는데 열리지는 않는 이상한 디스크에서 끝없이 되풀이하지 않는다.
            guard Self.isThere(job.url) else { needsScan = true; return }
            // 이미지는 열었는데 글자를 못 읽었으면, 다른 이미지도 모두 못 읽는 상태인지 본다.
            if problem == .notAnImage || problem == .tooLarge { try? await library.giveUp(on: job) }
            // 다른 것은 읽을 수 있으면 횟수를 센 채로 두고 다시 해 본다. 잠깐 안 된 것일 수 있다.
            else if await !reader.isWorking() { await stop(at: job) }
        } catch Worker.Failure.notPermitted {
            // 이미지마다 포기로 적으면 권한을 다시 줘도 읽지 않게 된다. 이 폴더만 건너뛴다.
            status.unreachable.insert(job.folder)
            try? await library.putBack(job)
        } catch {
            // 프로세스가 죽었거나 너무 오래 걸렸다. 이미지 탓이면 횟수를 센 채로 두고 다시 해 본다.
            if await !reader.isWorking() { await stop(at: job) }
        }
    }

    /// 글자 읽기가 아예 안 된다. 이미지마다 포기로 적지 않고 멈춘다.
    private func stop(at job: Library.Job) async {
        status.trouble = .reader
        try? await library.putBack(job)
    }

    private static func isThere(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) && !CloudFile.isAt(url)
    }

    private func publish() async {
        if let counts = try? await library.counts() { status.counts = counts }
        report.yield(status)
    }
}
