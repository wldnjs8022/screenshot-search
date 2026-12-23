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

    @Test func typesOneKeyAtATime() {
        #expect(Evaluation.typing("요금 a") == ["요", "욕", "요그", "요금", "요금 ", "요금 a"])
        #expect(Evaluation.typing("GPT-4") == ["GP", "GPT", "GPT-", "GPT-4"])
    }

    /// 화면에 적힌 단어는 그 화면을 찾아야 하고, 치는 도중에도 목록에서 사라지면 안 된다. 단어 4,588개 가운데 서른 개에 하나씩만 본다.
    @Test func everyWordFindsItsScreenWhileTyping() async throws {
        let library = try await Evaluation(folder: Self.folder).libraryFromStoredText()
        var number = 0
        for shot in try await library.search("", limit: 100).results.map(\.shot) {
            for word in Set(shot.lines.flatMap { $0.text.split(separator: " ") }.map(String.init)).sorted() where !Query(word).isTooShort {
                number += 1
                guard number % 30 == 0 else { continue }
                for typed in Evaluation.typing(word) {
                    let found = try await library.search(typed, correctingTypos: false, limit: 100)
                    #expect(found.results.contains { $0.id == shot.id }, "\(shot.url.lastPathComponent)의 ‘\(word)’를 ‘\(typed)’까지 쳤을 때")
                }
            }
        }
        #expect(number > 4_000)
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
