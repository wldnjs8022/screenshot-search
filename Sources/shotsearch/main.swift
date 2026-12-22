import Foundation
import ShotCore

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case "eval":
    let evaluation = try Evaluation(folder: URL(filePath: arguments.count > 1 ? arguments[1] : "eval", directoryHint: .isDirectory))
    let library = try await evaluation.libraryFromStoredText()
    let outcomes = try await evaluation.run(on: library)
    let scores = Evaluation.scores(of: outcomes)
    for type in Evaluation.types {
        guard let score = scores[type] else { continue }
        print("\(type)\t1위 \(score.first)/\(score.questions)\t5위 안 \(score.topFive)/\(score.questions)\t결과 없음 \(score.nothing)")
    }
    if arguments.contains("--all") {
        for outcome in outcomes where outcome.rank != 1 && ["exact", "partial", "typo"].contains(outcome.question.type) {
            print(outcome.question.id, outcome.question.type, outcome.question.text, "순위", outcome.rank ?? 0, "고침", outcome.reading ?? "-")
        }
    }
default:
    print("shotsearch eval [평가 폴더]")
}
