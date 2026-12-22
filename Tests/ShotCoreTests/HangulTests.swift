import Foundation
import Testing
@testable import ShotCore

private func keys(_ text: String, spaces: SearchText.Spaces = .droppedNextToHangul) -> String {
    String(scalars: SearchText(text, spaces: spaces).keys().scalars)
}

@Suite struct HangulTests {
    @Test(arguments: [
        ("요금", "ㅇㅛㄱㅡㅁ"), ("위내시경", "ㅇㅜㅣㄴㅐㅅㅣㄱㅕㅇ"), ("값이 닭과", "ㄱㅏㅂㅅㅇㅣㄷㅏㄹㄱㄱㅗㅏ"), ("Wi-Fi 비번", "wi fiㅂㅣㅂㅓㄴ"),
    ])
    func splitsIntoKeys(_ text: String, _ expected: String) { #expect(keys(text) == expected) }

    /// 한글을 치는 도중의 모든 모습이 완성된 글자의 앞부분이어야, 덜 친 글자로도 찾을 수 있다.
    @Test(arguments: ["요금표", "위내시경", "무선 청소기", "반품 접수", "가계부", "괜찮다", "값어치", "읽었습니다", "뷁"])
    func everyKeystrokeIsAPrefix(_ word: String) {
        let whole = Hangul.keys(of: SearchText(word, spaces: .droppedNextToHangul).scalars)
        for count in 1...whole.count {
            let shown = String(scalars: Hangul.compose(Array(whole.prefix(count))))
            #expect(String(scalars: whole).hasPrefix(keys(shown)), "\(shown)")
        }
        #expect(String(scalars: Hangul.compose(whole)) == word.filter { $0 != " " })
    }

    @Test func compatibilityWithDecomposedText() {
        #expect(keys("결제 확인".decomposedStringWithCanonicalMapping) == keys("결제 확인"))
    }

    @Test(arguments: [("dhkdlvkdl", "와이파이"), ("wjstp rPdir", "전세 계약"), ("dyrma", "요금")])
    func readsHangulTypedInLatin(_ typed: String, _ meant: String) { #expect(Hangul.readAsHangul(typed) == meant) }

    @Test(arguments: ["license", "docker run", "3000", "a", "wifi 비번"])
    func leavesRealLatinAlone(_ typed: String) { #expect(Hangul.readAsHangul(typed) == nil) }

    @Test func readsLatinTypedInHangul() {
        #expect(Hangul.readAsLatin("ㅣㅑㅊ둔ㄷ") == "license")
        #expect(Hangul.readAsLatin("요금표") == nil)
    }
}

@Suite struct SearchTextTests {
    @Test func spacesNextToHangulDoNotMatter() {
        #expect(keys("요금 표") == keys("요금표"))
        #expect(keys("오전 10시 위내\n시경 예약").contains(keys("위내시경")))
        #expect(keys("No space left, 3,000원") == "no space left 3000ㅇㅜㅓㄴ")
    }

    @Test func foldsWidthAndCase() { #expect(keys("ＡＢＣ　１２３ Docker") == "abc 123 docker") }

    @Test func remembersWhereEachLetterCameFrom() {
        let text = "총 3,000원!"
        let scalars = Array(text.unicodeScalars)
        let prepared = SearchText(text, spaces: .kept)
        #expect(zip(prepared.scalars, prepared.origin).allSatisfy { $0 == " " || $0 == scalars[Int($1)] })
    }

    @Test func emptyAndSymbolsOnly() {
        #expect(SearchText("", spaces: .kept).scalars.isEmpty)
        #expect(SearchText(" -!?… ", spaces: .kept).scalars.isEmpty)
    }
}

@Suite struct TypoTests {
    private func distance(_ word: String, _ text: String, allowing limit: Int = 2) -> Int? {
        let word = SearchText(word, spaces: .droppedNextToHangul).keys().scalars
        let text = SearchText(text, spaces: .droppedNextToHangul).keys().scalars
        return Typo.closest(to: word, in: text, allowing: limit)?.distance
    }

    @Test func countsKeystrokes() {
        #expect(distance("환률", "오늘의 환율 정보") == 1)
        #expect(distance("김치찌게", "묵은지 김치찌개 레시피") == 1)
        #expect(distance("confilct", "merge conflict in main") == 1)
        #expect(distance("영수증", "영수증") == 0)
        #expect(distance("영수증", "전혀 다른 말", allowing: 1) == nil)
    }

    @Test func shortWordsAreNeverCorrected() {
        #expect(Typo.allowed(for: 4) == 0)
        #expect(Typo.allowed(for: 5) == 1)
        #expect(Typo.allowed(for: 9) == 2)
    }

    /// 고친 단어를 화면에 보여주므로, 색인에서 찾은 조각이 온전한 글자여야 한다.
    @Test(arguments: [("김치찌게", "묵은지 김치찌개 레시피", "김치찌개"), ("모니커", "27인치 모니터 추천", "모니터"), ("confilct", "a merge conflict here", "conflict")])
    func findsThePieceItself(_ typed: String, _ text: String, _ expected: String) throws {
        let word = SearchText(typed, spaces: .kept).keys().scalars
        let keys = SearchText(text, spaces: .droppedNextToHangul).keys().scalars
        let near = try #require(Typo.closest(to: word, in: keys, allowing: 2))
        #expect(near.pieces.map { String(scalars: Hangul.compose($0)) }.contains(expected))
    }
}
