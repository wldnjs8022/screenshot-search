import Foundation

/// 폴더를 지켜보며 새 스크린샷을 읽어 라이브러리에 넣는다. 한 번에 한 장씩, 최근 것부터 읽는다.
public actor Indexer {
    public struct Status: Sendable, Equatable {
        public var counts = LibraryCounts()
        public var isReading = false
        /// 지금 열 수 없는 폴더. 외장 디스크가 빠졌거나 권한이 없을 때다. 전에 읽은 글자는 그대로 둔다.
        public var unreachable: Set<Int64> = []
        public init() {}
    }

    /// 상태가 바뀔 때마다 최신 것 하나를 준다.
    public nonisolated let updates: AsyncStream<Status>
    private let report: AsyncStream<Status>.Continuation
    private let library: Library
    private let reader: any ImageReader
    private var scanner = FolderScanner()
    private var watchers: [Int64: FolderWatcher] = [:]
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

    /// 폴더 목록이 바뀌었을 때도 다시 부른다.
    public func watch() async throws {
        let folders = try await library.folders()
        watchers = watchers.filter { id, _ in folders.contains { $0.id == id } }
        for folder in folders where watchers[folder.id] == nil {
            watchers[folder.id] = FolderWatcher(path: folder.path) { [weak self] in Task { await self?.scan() } }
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

    public func waitUntilDone() async { while let work { await work.value } }

    private func workUntilDone() async {
        while true {
            if needsScan {
                needsScan = false
                await scanFolders()
            }
            let job = try? await library.nextJob()
            if let job {
                status.isReading = true
                await read(job)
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
        guard let folders = try? await library.folders() else { return }
        status.unreachable = []
        for folder in folders {
            do {
                try await library.reconcile(folder: folder.id, with: try scanner.scan(folder))
            } catch {
                status.unreachable.insert(folder.id)
            }
        }
        await publish()
    }

    private func read(_ job: Library.Job) async {
        do {
            try await library.save(try await reader.read(job.url), for: job)
        } catch Worker.Failure.unreadable {
            try? await library.giveUp(on: job)
        } catch {
            // 프로세스가 죽었거나 너무 오래 걸렸다. 횟수는 이미 세었으니 다음 차례에 다시 해 본다.
        }
    }

    private func publish() async {
        if let counts = try? await library.counts() { status.counts = counts }
        report.yield(status)
    }
}
