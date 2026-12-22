import Foundation

/// 이미지를 읽어 주는 것. 시험에서는 가짜로 바꾼다.
public protocol ImageReader: Sendable {
    func read(_ url: URL) async throws -> Reading
    /// 한동안 읽을 것이 없을 때 부른다. 다음에 읽을 때 다시 켜진다.
    func rest() async
}

/// 글자 읽기 전용 프로세스와 나누는 말. 한 줄에 JSON 하나씩, 파이프로만 주고받는다.
private struct Request: Codable { var path: String }
private struct Answer: Codable { var reading: Reading?; var problem: String? }

/// 글자 읽기 전용 프로세스 쪽. 요청이 끊기면 끝난다.
public enum WorkerProcess {
    /// 이 인자로 실행하면 글자 읽기 전용 프로세스가 된다.
    public static let argument = "ocr-worker"

    public static func run() -> Never {
        // 시스템 라이브러리가 표준 출력에 무언가 찍어도 답과 섞이지 않게 한다.
        let output = FileHandle(fileDescriptor: dup(STDOUT_FILENO), closeOnDealloc: true)
        dup2(STDERR_FILENO, STDOUT_FILENO)
        while let line = readLine() {
            autoreleasepool {
                var answer = Answer()
                do {
                    let request = try JSONDecoder().decode(Request.self, from: Data(line.utf8))
                    answer.reading = try TextReader.read(URL(filePath: request.path))
                } catch {
                    answer.problem = "\(error)"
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
        case unreadable(String)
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

    private func ask(_ request: Request) throws -> Reading {
        if process?.isRunning != true { try start() }
        guard let process, let input, let output else { throw Failure.crashed }

        let deadline = Deadline(process.processIdentifier, after: timeout)
        defer { deadline.cancel() }
        do {
            try input.write(contentsOf: try JSONEncoder().encode(request) + Data("\n".utf8))
            let answer = try JSONDecoder().decode(Answer.self, from: try nextLine(from: output))
            if let reading = answer.reading { return reading }
            throw Failure.unreadable(answer.problem ?? "")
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
        // 죽은 프로세스에 쓰다가 앱까지 끝나지 않게 한다.
        _ = fcntl(requests.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        try new.run()
        process = new
        input = requests.fileHandleForWriting
        output = answers.fileHandleForReading
        received = Data()
    }

    private func stop() {
        guard let process else { return }
        if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        process.waitUntilExit()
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
