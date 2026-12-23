import Foundation
import ShotCore

let usage = """
    개발과 시험에 쓰는 도구다. 앱의 색인은 열지 않는다.

    shotsearch index <폴더>… [--every-image]   폴더의 스크린샷을 읽어 색인한다. 바뀐 것만 다시 읽는다.
                                              --every-image를 붙이면 스크린샷이 아닌 이미지도 읽는다.
    shotsearch search <검색어>                 스크린샷을 찾는다.
    shotsearch status                          폴더와 읽은 이미지 수를 보여준다.
    shotsearch forget                          읽은 글자와 폴더 설정을 모두 지운다. 이미지는 그대로 둔다.
    shotsearch read <이미지>                   이미지 한 장에서 읽은 글자를 보여준다.
    shotsearch eval [--images] [--misses]      평가 자료로 점수를 낸다. --images를 붙이면 이미지부터 다시 읽고,
                                              --misses를 붙이면 1위로 찾지 못한 검색어를 보여준다.
    shotsearch eval --orders <횟수>            찍은 순서를 섞어 가며 여러 번 재고 평균을 낸다.
    shotsearch speed                          검색어를 한 글쇠씩 치며 걸리는 시간을 잰다. 많은 이미지로 재려면 --text를 준다.

    --library <파일>  색인 파일의 위치. index, search, status, forget에 꼭 필요하다.
    --eval <폴더>     평가 자료의 위치. 없으면 eval.
    --save <파일>     eval이 이미지에서 읽은 글자를 저장한다.
    --text <파일>     eval과 speed가 ocr.jsonl 대신 쓸 글자.
    --queries <파일>  eval이 queries.jsonl 대신 쓸 검색어.
    --shuffle <숫자>  eval이 찍은 순서를 섞는다. 숫자가 같으면 순서도 같다.
    """

/// 이름이 있는 것(--library)과 없는 것(검색어)을 나눈다.
struct Arguments {
    var words: [String] = []
    var flags: Set<String> = []
    var values: [String: String] = [:]

    init(_ arguments: some Sequence<String>) throws {
        var rest = Array(arguments)[...]
        while let next = rest.popFirst() {
            switch next {
            case "--library", "--eval", "--save", "--orders", "--shuffle", "--text", "--queries":
                guard let value = rest.popFirst() else { throw Problem("\(next) 뒤에 값이 필요합니다.") }
                values[next] = value
            case "--every-image", "--images", "--misses", "--help": flags.insert(next)
            default:
                guard !next.hasPrefix("--") else { throw Problem("모르는 옵션입니다: \(next)") }
                words.append(next)
            }
        }
    }
}

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ description: String) { errorDescription = description }
}

func explain(_ error: any Error) -> String {
    switch error {
    case Worker.Failure.unreadable(.tooLarge): "너무 큰 이미지입니다."
    case Worker.Failure.unreadable: "읽을 수 없는 이미지입니다."
    case Worker.Failure.notPermitted: "이 폴더를 읽을 권한이 없습니다."
    case Worker.Failure.crashed, Worker.Failure.tookTooLong: "이 이미지를 읽다가 글자 읽기 프로세스가 끝났습니다."
    default: error.localizedDescription
    }
}

func openLibrary(_ arguments: Arguments) throws -> Library {
    // 앱의 색인을 기본값으로 두면, 개발하다가 진짜 스크린샷의 글자를 화면이나 기록에 쏟아 내기 쉽다.
    guard let file = arguments.values["--library"] else { throw Problem("--library <파일>이 필요합니다.") }
    return try Library(at: URL(filePath: file))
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
    let indexer = Indexer(library: library, reader: worker(), patience: .seconds(3_600))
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

/// 홈 폴더의 경로에는 계정 이름이 들어 있다. 출력은 어딘가에 붙여 넣기 쉬우므로 ~로 줄인다.
func shortened(_ path: String) -> String { (path as NSString).abbreviatingWithTildeInPath }

func show(_ library: Library) async throws {
    for folder in try await library.folders() {
        let isThere = FileManager.default.isReadableFile(atPath: folder.path)
        print("폴더  \(shortened(folder.path))\(folder.includesEveryImage ? "  (모든 이미지)" : "")\(isThere ? "" : "  (열 수 없음)")")
    }
    let counts = try await library.counts()
    print("읽음 \(counts.read), 기다림 \(counts.waiting), 못 읽음 \(counts.failed), iCloud에만 있음 \(counts.onlyInCloud)")
}

func search(_ arguments: Arguments) async throws {
    let text = arguments.words.dropFirst().joined(separator: " ")
    let found = try await openLibrary(arguments).search(text, limit: 20)
    if let reading = found.reading { print("‘\(reading)’(으)로 찾았습니다.") }
    if !found.missing.isEmpty { print("없는 말: \(found.missing.joined(separator: ", "))") }
    if found.kind == .someWords { print("일부 단어만 맞는 것입니다.") }
    for result in found.results {
        let line = result.highlights.first.map { result.shot.lines[$0.line].text } ?? result.shot.lines.first?.text ?? ""
        print("\(result.shot.taken.formatted(date: .numeric, time: .shortened))  \(shortened(result.shot.url.path(percentEncoded: false)))\n    \(line)")
    }
    if found.results.isEmpty { print("찾은 것이 없습니다.") }
}

func openEvaluation(_ arguments: Arguments) throws -> Evaluation {
    let folder = URL(filePath: arguments.values["--eval"] ?? "eval", directoryHint: .isDirectory)
    guard FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) else { throw Problem("평가 자료가 없습니다. 저장소 폴더에서 실행하거나 --eval <폴더>로 알려주세요.") }
    let questions = arguments.values["--queries"].map { URL(filePath: $0) } ?? folder.appending(path: "queries.jsonl")
    guard FileManager.default.fileExists(atPath: questions.path(percentEncoded: false)) else { throw Problem("검색어 파일이 없습니다: \(shortened(questions.path(percentEncoded: false)))") }
    return try Evaluation(folder: folder, questions: questions)
}

func evaluate(_ arguments: Arguments) async throws {
    let evaluation = try openEvaluation(arguments)
    let text = arguments.values["--text"].map { URL(filePath: $0) }
    if let times = arguments.values["--orders"].flatMap(Int.init) { return try await evaluateInManyOrders(evaluation, text, times) }

    let library = arguments.flags.contains("--images")
        ? try await evaluation.libraryFromImages(reader: worker())
        : try await evaluation.libraryFromStoredText(text, shuffle: arguments.values["--shuffle"].flatMap(UInt64.init))
    if let file = arguments.values["--save"] { try await evaluation.saveText(of: library, to: URL(filePath: file)) }
    let outcomes = try await evaluation.run(on: library)
    // 괄호는 바로 앞의 수 가운데 일부 단어만 맞은 것. 앱에서는 Return을 눌러야 보인다.
    print("종류\t1위\t5위 안\t(일부만)\t틀린 것\t(일부만)\t없음\t검색어")
    for (type, score) in Evaluation.scores(of: outcomes).sorted(by: { ordinal($0.key) < ordinal($1.key) }) {
        print("\(type)\t\(score.first)\t\(score.topFive)\t\(score.topFiveBySomeWords)\t\(score.onlyWrong)\t\(score.onlyWrongBySomeWords)\t\(score.nothing)\t\(score.questions)")
    }
    guard arguments.flags.contains("--misses") else { return }
    for outcome in outcomes where outcome.rank != 1 {
        print("\(outcome.question.id)\t\(outcome.question.type)\t\(outcome.question.text)\t순위 \(outcome.rank.map(String.init) ?? "없음")\t결과 \(outcome.count)개\t\(outcome.kind)\t\(outcome.reading ?? "")")
    }
}

func ordinal(_ type: String) -> Int { Evaluation.types.firstIndex(of: type) ?? .max }

func evaluateInManyOrders(_ evaluation: Evaluation, _ text: URL?, _ times: Int) async throws {
    var first: [String: Int] = [:], topFive: [String: Int] = [:], questions: [String: Int] = [:]
    for number in 1...max(times, 1) {
        for (type, score) in Evaluation.scores(of: try await evaluation.run(on: evaluation.libraryFromStoredText(text, shuffle: UInt64(number)))) {
            first[type, default: 0] += score.first
            topFive[type, default: 0] += score.topFive
            questions[type] = score.questions
        }
    }
    print("종류\t1위 평균\t5위 안 평균\t검색어\t(찍은 순서 \(times)가지)")
    for type in questions.keys.sorted(by: { (ordinal($0), $0) < (ordinal($1), $1) }) {
        func mean(_ sum: Int?) -> String { (Double(sum ?? 0) / Double(times)).formatted(.number.precision(.fractionLength(1))) }
        print("\(type)\t\(mean(first[type]))\t\(mean(topFive[type]))\t\(questions[type]!)")
    }
}

func measureSpeed(_ arguments: Arguments) async throws {
    let evaluation = try openEvaluation(arguments)
    let library = try await evaluation.libraryFromStoredText(arguments.values["--text"].map { URL(filePath: $0) }, shuffle: 1)
    let count = try await library.counts().read
    let clock = ContinuousClock()
    let texts = evaluation.questions.map(\.text)
    for (name, typed, correcting) in [("치는 중, 글쇠를 누를 때마다", texts.flatMap(Evaluation.typing), false), ("다 치고 멈췄을 때, 오타까지", texts, true)] {
        var times: [Duration] = []
        for text in typed { times.append(try await clock.measure { _ = try await library.search(text, correctingTypos: correcting) }) }
        times.sort()
        func at(_ share: Double) -> String { times[Int(Double(times.count - 1) * share)].formatted(.units(allowed: [.milliseconds], fractionalPart: .show(length: 1))) }
        print("\(name)\t이미지 \(count.formatted())장\t검색 \(times.count.formatted())번\t중간 \(at(0.5))\t95% \(at(0.95))\t최대 \(at(1))")
    }
}

if CommandLine.arguments.dropFirst().first == WorkerProcess.argument { WorkerProcess.run() }
CloudFile.neverDownload()
do {
    let arguments = try Arguments(CommandLine.arguments.dropFirst())
    switch arguments.flags.contains("--help") ? nil : arguments.words.first {
    case "index": try await index(arguments)
    case "search": try await search(arguments)
    case "status": try await show(try openLibrary(arguments))
    case "forget":
        try await openLibrary(arguments).deleteEverything()
        print("읽은 글자와 폴더 설정을 모두 지웠습니다.")
    case "read":
        guard let path = arguments.words.dropFirst().first else { throw Problem("이미지를 알려주세요: shotsearch read <이미지>") }
        try await worker().read(URL(filePath: path)).lines.forEach { print($0.text) }
    case "eval": try await evaluate(arguments)
    case "speed": try await measureSpeed(arguments)
    default: print(usage)
    }
} catch {
    FileHandle.standardError.write(Data("\(explain(error))\n".utf8))
    exit(1)
}
