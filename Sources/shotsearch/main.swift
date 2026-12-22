import Foundation
import ShotCore

let usage = """
    shotsearch index <폴더>… [--every-image]   폴더의 스크린샷을 읽어 색인한다. 바뀐 것만 다시 읽는다.
    shotsearch search <검색어> [--newest]      스크린샷을 찾는다.
    shotsearch status                          폴더와 읽은 이미지 수를 보여준다.
    shotsearch forget                          읽은 글자를 모두 지운다. 이미지는 그대로 둔다.
    shotsearch read <이미지>                   이미지 한 장에서 읽은 글자를 보여준다.
    shotsearch eval [--images] [--misses]      평가 자료로 점수를 낸다. --images를 붙이면 이미지부터 다시 읽는다.
    shotsearch speed [이미지 수]               이미지가 많을 때 검색 속도를 잰다.

    --library <파일>  색인 파일의 위치. 없으면 앱과 같은 색인을 쓴다.
    --eval <폴더>     평가 자료의 위치. 없으면 eval.
    --save <파일>     eval이 이미지에서 읽은 글자를 저장한다.
    """

/// 이름이 있는 것(--newest)과 없는 것(검색어)을 나눈다.
struct Arguments {
    var words: [String] = []
    var flags: Set<String> = []
    var values: [String: String] = [:]

    init(_ arguments: some Sequence<String>) throws {
        var rest = Array(arguments)[...]
        while let next = rest.popFirst() {
            switch next {
            case "--library", "--eval", "--save":
                guard let value = rest.popFirst() else { throw Problem("\(next) 뒤에 값이 필요합니다.") }
                values[next] = value
            case "--every-image", "--newest", "--images", "--misses", "--help": flags.insert(next)
            default:
                guard !next.hasPrefix("--") else { throw Problem("모르는 옵션입니다: \(next)") }
                words.append(next)
            }
        }
    }
}

struct Problem: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

func openLibrary(_ arguments: Arguments) throws -> Library {
    try Library(at: arguments.values["--library"].map { URL(filePath: $0) } ?? Library.standardLocation)
}

func worker() -> Worker { Worker(executable: Bundle.main.executableURL!) }

func index(_ arguments: Arguments) async throws {
    let library = try openLibrary(arguments)
    for path in arguments.words.dropFirst() {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue else { throw Problem("폴더가 없습니다: \(path)") }
        try await library.addFolder(URL(filePath: path, directoryHint: .isDirectory), includingEveryImage: arguments.flags.contains("--every-image"))
    }
    guard try await !library.folders().isEmpty else { throw Problem("먼저 폴더를 알려주세요: shotsearch index <폴더>") }
    let indexer = Indexer(library: library, reader: worker())
    let progress = Task {
        guard isatty(STDERR_FILENO) == 1 else { return }
        for await status in indexer.updates where status.isReading {
            FileHandle.standardError.write(Data("\r읽는 중: \(status.counts.read) / \(status.counts.read + status.counts.waiting) ".utf8))
        }
    }
    await indexer.scan()
    await indexer.waitUntilDone()
    progress.cancel()
    if isatty(STDERR_FILENO) == 1 { FileHandle.standardError.write(Data("\r\u{1B}[K".utf8)) }
    try await show(library)
}

func show(_ library: Library) async throws {
    for folder in try await library.folders() {
        let isThere = FileManager.default.isReadableFile(atPath: folder.path)
        print("폴더  \(folder.path)\(folder.includesEveryImage ? "  (모든 이미지)" : "")\(isThere ? "" : "  (열 수 없음)")")
    }
    let counts = try await library.counts()
    print("읽음 \(counts.read), 기다림 \(counts.waiting), 못 읽음 \(counts.failed), iCloud에만 있음 \(counts.onlyInCloud)")
}

func search(_ arguments: Arguments) async throws {
    let text = arguments.words.dropFirst().joined(separator: " ")
    let found = try await openLibrary(arguments).search(text, order: arguments.flags.contains("--newest") ? .newest : .relevance, limit: 20)
    if let reading = found.reading { print("‘\(reading)’(으)로 찾았습니다.") }
    if found.results.first?.kind == .someWords { print("모든 단어가 있는 것은 없습니다. 일부만 맞는 것입니다.") }
    for result in found.results {
        let line = result.highlights.first.map { result.shot.lines[$0.line].text } ?? result.shot.lines.first?.text ?? ""
        print("\(result.shot.taken.formatted(date: .numeric, time: .shortened))  \(result.shot.url.path(percentEncoded: false))\n    \(line)")
    }
    if found.results.isEmpty { print("찾은 것이 없습니다.") }
}

func evaluate(_ arguments: Arguments) async throws {
    let evaluation = try Evaluation(folder: URL(filePath: arguments.values["--eval"] ?? "eval", directoryHint: .isDirectory))
    let library = arguments.flags.contains("--images")
        ? try await evaluation.libraryFromImages(reader: worker())
        : try await evaluation.libraryFromStoredText(arguments.words.dropFirst().first.map { URL(filePath: $0) })
    if let file = arguments.values["--save"] { try await evaluation.saveText(of: library, to: URL(filePath: file)) }
    let outcomes = try await evaluation.run(on: library)
    let scores = Evaluation.scores(of: outcomes)
    print("종류\t1위\t5위 안\t검색어")
    for type in Evaluation.types {
        guard let score = scores[type] else { continue }
        print("\(type)\t\(score.first)\t\(score.topFive)\t\(score.questions)")
    }
    guard arguments.flags.contains("--misses") else { return }
    for outcome in outcomes where outcome.rank != 1 {
        print("\(outcome.question.id)\t\(outcome.question.type)\t\(outcome.question.text)\t순위 \(outcome.rank.map(String.init) ?? "없음")\t결과 \(outcome.count)개\t\(outcome.reading ?? "")")
    }
}

func measureSpeed(_ arguments: Arguments) async throws {
    let evaluation = try Evaluation(folder: URL(filePath: arguments.values["--eval"] ?? "eval", directoryHint: .isDirectory))
    let count = arguments.words.dropFirst().first.flatMap(Int.init) ?? 10_000
    let library = try await evaluation.libraryOfMixedLines(count: count)
    let clock = ContinuousClock()
    for (name, correcting) in [("치는 중(오타를 고치지 않음)", false), ("멈췄을 때(오타까지)", true)] {
        var times: [Duration] = []
        for question in evaluation.questions {
            times.append(try await clock.measure { _ = try await library.search(question.text, correctingTypos: correcting) })
        }
        times.sort()
        func at(_ share: Double) -> String { times[Int(Double(times.count - 1) * share)].formatted(.units(allowed: [.milliseconds], fractionalPart: .show(length: 1))) }
        print("\(name)\t이미지 \(count)장\t중간 \(at(0.5))\t95% \(at(0.95))\t최대 \(at(1))")
    }
}

if CommandLine.arguments.dropFirst().first == WorkerProcess.argument { WorkerProcess.run() }
do {
    let arguments = try Arguments(CommandLine.arguments.dropFirst())
    switch arguments.flags.contains("--help") ? nil : arguments.words.first {
    case "index": try await index(arguments)
    case "search": try await search(arguments)
    case "status": try await show(try openLibrary(arguments))
    case "forget":
        try await openLibrary(arguments).deleteAllText()
        print("읽은 글자를 모두 지웠습니다. 폴더 설정은 남아 있습니다.")
    case "read":
        guard let path = arguments.words.dropFirst().first else { throw Problem("이미지를 알려주세요: shotsearch read <이미지>") }
        try await worker().read(URL(filePath: path)).lines.forEach { print($0.text) }
    case "eval": try await evaluate(arguments)
    case "speed": try await measureSpeed(arguments)
    default: print(usage)
    }
} catch {
    FileHandle.standardError.write(Data("\(error)\n".utf8))
    exit(1)
}
