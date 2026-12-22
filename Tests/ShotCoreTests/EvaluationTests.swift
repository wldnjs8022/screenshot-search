import Foundation
import Testing
@testable import ShotCore

/// 평가 자료의 점수가 떨어지면 실패한다.
@Test func scoresDoNotDrop() async throws {
    let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../eval").standardizedFileURL
    let evaluation = try Evaluation(folder: folder)
    let scores = Evaluation.scores(of: try await evaluation.run(on: evaluation.libraryFromStoredText()))
    #expect(scores["exact"]?.first == 18)
    #expect(scores["partial"]?.first == 18)
    #expect(try #require(scores["typo"]).first >= 16)
    #expect(try #require(scores["typo"]).topFive >= 17)
}
