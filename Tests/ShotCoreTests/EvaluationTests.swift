import Foundation
import Testing
@testable import ShotCore

/// 평가 자료의 점수가 떨어지면 실패한다.
@Suite struct EvaluationTests {
    private static let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../eval").standardizedFileURL

    @Test func scoresDoNotDrop() async throws {
        let evaluation = try Evaluation(folder: Self.folder)
        let scores = Evaluation.scores(of: try await evaluation.run(on: evaluation.libraryFromStoredText()))
        #expect(scores["exact"]?.first == 18)
        #expect(scores["partial"]?.first == 18)
        #expect(try #require(scores["typo"]).first >= 17)

        // 화면에 없는 말로 찾은 것. 엉뚱한 이미지를 바로 보여주기보다 없다고 말해야 한다.
        let hopeless = ["paraphrase", "crosslingual", "descriptive", "visual"].compactMap { scores[$0] }
        #expect(hopeless.reduce(0) { $0 + $1.questions } == 72)
        #expect(hopeless.reduce(0) { $0 + $1.onlyWrong - $1.onlyWrongBySomeWords } <= 3)
    }

    /// 한 글쇠를 틀린 검색어 2,242개 가운데 스무 개에 하나씩만 본다. 전부는 `shotsearch eval --queries eval/slips.jsonl`로 잰다.
    @Test func oneWrongKeyIsForgiven() async throws {
        let evaluation = try Evaluation(folder: Self.folder, questions: Self.folder.appending(path: "slips.jsonl"))
        let outcomes = try await evaluation.run(on: evaluation.libraryFromStoredText(), every: 20)
        let found = outcomes.count { ($0.rank ?? .max) <= 5 }
        #expect(outcomes.count == 113)
        #expect(Double(found) / Double(outcomes.count) >= 0.97, "\(found)/\(outcomes.count)")
    }
}
