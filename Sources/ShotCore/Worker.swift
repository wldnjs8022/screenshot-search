import Foundation

/// 이미지를 읽어 주는 것. 시험에서는 가짜로 바꾼다.
public protocol ImageReader: Sendable {
    func read(_ url: URL) async throws -> Reading
    /// 한동안 읽을 것이 없을 때 부른다. 다음에 읽을 때 다시 켜진다.
    func rest() async
    /// 이미지와 상관없이 일을 할 수 있는 상태인지. 이미지를 읽다가 죽었을 때, 누구 탓인지 알아보는 데 쓴다.
    func isWorking() async -> Bool
}

/// iCloud에만 있는 파일.
public enum CloudFile {
    /// 이 프로세스가 파일을 열어도 내려받지 않게 한다. 작은 그림을 보여주려고 원본을 몰래 내려받으면 안 된다.
    public static func neverDownload() {
        setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_PROCESS, IOPOL_MATERIALIZE_DATALESS_FILES_OFF)
    }

    public static func isAt(_ url: URL) -> Bool {
        var info = stat()
        return lstat(url.path(percentEncoded: false), &info) == 0 && info.st_flags & UInt32(SF_DATALESS) != 0
    }
}

/// 글자 읽기 전용 프로세스와 나누는 말. 한 줄에 JSON 하나씩, 파이프로만 주고받는다.
private struct Request: Codable { var path: String }
private struct Answer: Codable { var reading: Reading?; var problem: TextReader.Failure? }

/// 글자 읽기 전용 프로세스 쪽. 요청이 끊기면 끝난다.
public enum WorkerProcess {
    /// 이 인자로 실행하면 글자 읽기 전용 프로세스가 된다.
    public static let argument = "ocr-worker"
    /// 앱이 먼저 사라졌는데 이미지에서 멈춰 있으면, 이만큼 뒤에 스스로 끝낸다. 앱이 기다리는 시간보다 길다.
    private static let longest: UInt32 = 90

    public static func run() -> Never {
        CloudFile.neverDownload()
        // 시스템 라이브러리가 표준 출력에 무언가 찍어도 답과 섞이지 않게 한다.
        let output = FileHandle(fileDescriptor: dup(STDOUT_FILENO), closeOnDealloc: true)
        dup2(STDERR_FILENO, STDOUT_FILENO)
        while let line = readLine() {
            autoreleasepool {
                alarm(longest)
                defer { alarm(0) }
                var answer = Answer()
                do {
                    let request = try JSONDecoder().decode(Request.self, from: Data(line.utf8))
                    answer.reading = try TextReader.read(URL(filePath: request.path))
                } catch {
                    answer.problem = error as? TextReader.Failure ?? .couldNotRecognize
                }
                if let data = try? JSONEncoder().encode(answer) { try? output.write(contentsOf: data + Data("\n".utf8)) }
            }
        }
        exit(0)
    }
}

/// 글자 읽기 전용 프로세스를 켜고, 죽거나 멈추면 다시 켠다.
public final class Worker: ImageReader, @unchecked Sendable {
    public enum Failure: Error, Equatable {
        /// 읽는 도중에 프로세스가 죽었다.
        case crashed
        case tookTooLong
        /// 읽을 수 없는 파일이다. 다시 해도 같다.
        case unreadable(TextReader.Failure)
        /// 폴더를 읽을 권한이 없다.
        case notPermitted
    }

    private let executable: URL
    private let arguments: [String]
    private let timeout: TimeInterval
    // 아래는 모두 queue 안에서만 만진다.
    private let queue = DispatchQueue(label: "screenshot-search.worker", qos: .userInitiated)
    private var process: Process?
    private var input: FileHandle?
    private var output: FileHandle?
    private var received = Data()

    public init(executable: URL, arguments: [String] = [WorkerProcess.argument], timeout: TimeInterval = 60) {
        self.executable = executable
        self.arguments = arguments
        self.timeout = timeout
    }

    deinit { process?.terminate() }

    public func read(_ url: URL) async throws -> Reading {
        try await withCheckedThrowingContinuation { continuation in
            queue.async { continuation.resume(with: Result { try self.ask(Request(path: url.path(percentEncoded: false))) }) }
        }
    }

    public func rest() async {
        await withCheckedContinuation { continuation in
            queue.async { self.stop(); continuation.resume() }
        }
    }

    public func isWorking() async -> Bool {
        do { _ = try await read(URL(filePath: "/dev/null")); return true }
        catch Failure.unreadable { return true }
        catch { return false }
    }

    private func ask(_ request: Request) throws -> Reading {
        if process?.isRunning != true { try start() }
        guard let process, let input, let output else { throw Failure.crashed }

        let deadline = Deadline(process.processIdentifier, after: timeout)
        defer { deadline.cancel() }
        do {
            try input.write(contentsOf: try JSONEncoder().encode(request) + Data("\n".utf8))
            let answer = try JSONDecoder().decode(Answer.self, from: try nextLine(from: output))
            if let reading = answer.reading { return reading }
            throw answer.problem == .notPermitted ? Failure.notPermitted : .unreadable(answer.problem ?? .couldNotRecognize)
        } catch let failure as Failure where failure != .crashed {
            throw failure
        } catch {
            stop()
            throw deadline.passed ? Failure.tookTooLong : .crashed
        }
    }

    private func start() throws {
        stop()
        let new = Process(), requests = Pipe(), answers = Pipe()
        new.executableURL = executable
        new.arguments = arguments
        new.standardInput = requests
        new.standardOutput = answers
        new.standardError = FileHandle.nullDevice
        // 처음에는 수천 장을 읽는다. 맥이 한가하면 속도가 같고, 바쁘면 쓰고 있는 앱에 양보한다.
        new.qualityOfService = .utility
        // 죽은 프로세스에 쓰다가 앱까지 끝나지 않게 한다.
        _ = fcntl(requests.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try new.run()
        process = new
        input = requests.fileHandleForWriting
        output = answers.fileHandleForReading
        received = Data()
    }

    /// 끝나기를 기다리지 않는다. `waitUntilExit()`은 다른 스레드에서 켠 프로세스가 이미 끝났으면 영원히 기다릴 수 있고,
    /// 끝난 프로세스를 거두는 일은 Foundation이 알아서 한다.
    private func stop() {
        guard let process else { return }
        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        try? input?.close()
        try? output?.close()
        self.process = nil; input = nil; output = nil
    }

    private func nextLine(from output: FileHandle) throws -> Data {
        var chunk = [UInt8](repeating: 0, count: 65_536)
        while true {
            if let end = received.firstIndex(of: 0x0A) {
                let line = received[..<end]
                received = Data(received[(end + 1)...])
                return Data(line)
            }
            let count = Darwin.read(output.fileDescriptor, &chunk, chunk.count)
            if count < 0, errno == EINTR { continue }
            guard count > 0 else { throw Failure.crashed }
            received.append(contentsOf: chunk[..<count])
        }
    }

    /// 정한 시간이 지나면 프로세스를 끝낸다.
    private final class Deadline: @unchecked Sendable {
        private let lock = NSLock()
        private var isOver = false
        private var didPass = false

        init(_ process: pid_t, after seconds: TimeInterval) {
            DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [weak self] in
                self?.lock.withLock {
                    guard self?.isOver == false else { return }
                    self?.didPass = true
                    kill(process, SIGKILL)
                }
            }
        }

        func cancel() { lock.withLock { isOver = true } }
        var passed: Bool { lock.withLock { didPass } }
    }
}
