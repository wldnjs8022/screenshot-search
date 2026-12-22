import Foundation
import Testing
@testable import ShotCore

private func keys(_ text: String) -> String { String(scalars: SearchText(text).keys().scalars) }

@Suite struct HangulTests {
    @Test(arguments: [
        ("요금", "ㅇㅛㄱㅡㅁ"), ("위내시경", "ㅇㅜㅣㄴㅐㅅㅣㄱㅕㅇ"), ("값이 닭과", "ㄱㅏㅂㅅㅇㅣㄷㅏㄹㄱㄱㅗㅏ"), ("Wi-Fi 비번", "wi fiㅂㅣㅂㅓㄴ"),
    ])
    func splitsIntoKeys(_ text: String, _ expected: String) { #expect(keys(text) == expected) }

    /// 한글을 치는 도중의 모든 모습이 완성된 글자의 앞부분이어야, 덜 친 글자로도 찾을 수 있다.
    @Test(arguments: ["요금표", "위내시경", "무선 청소기", "반품 접수", "가계부", "괜찮다", "값어치", "읽었습니다", "뷁"])
    func everyKeystrokeIsAPrefix(_ word: String) {
        let whole = Hangul.keys(of: SearchText(word).scalars)
        for count in 1...whole.count {
            let shown = String(scalars: Hangul.compose(Array(whole.prefix(count))))
            #expect(String(scalars: whole).hasPrefix(keys(shown)), "\(shown)")
        }
        #expect(String(scalars: Hangul.compose(whole)) == word.filter { $0 != " " })
    }

    @Test func compatibilityWithDecomposedText() {
        #expect(keys("결제 확인".decomposedStringWithCanonicalMapping) == keys("결제 확인"))
    }

    /// 친 것, 되돌린 것들.
    @Test(arguments: [
        ("dhkdlvkdl", ["와이파이"]), ("wjstp rPdir", ["전세 계약"]), ("dyrma vy", ["요금 표", "요금 vy"]),
        // 치는 중인 마지막 글자, 숫자와 기호, 섞어 친 영어
        ("dyrmav", ["요금ㅍ"]), ("3dnjf", ["3월"]), ("ghldml.", ["회의."]), ("zoom ghldml", ["zoom 회의"]), ("DB dusruf", ["DB 연결"]), ("db dusruf", ["유 연결", "db 연결"]),
        ("ㅣㅑㅊ둔ㄷ", ["license"]), ("햣 ㅔㅕ노", ["git push", "햣 push"]), ("요금 ㅔㅇㄹ", ["dyrma pdf", "요금 pdf"]),
        // 제대로 친 것
        ("license", []), ("compose", []), ("meeting", []), ("DB", []), ("요금표", []), ("와이파이 2층", []), ("104477", []), ("", []),
    ] as [(String, [String])])
    func readsTheOtherKeyboard(_ typed: String, _ meant: [String]) { #expect(Hangul.otherReadings(of: typed) == meant) }
}

@Suite struct SearchTextTests {
    @Test func spacesNextToHangulDoNotMatter() {
        #expect(keys("요금 표") == keys("요금표"))
        #expect(keys("오전 10시 위내\n시경 예약").contains(keys("위내시경")))
        #expect(keys("No space left, 3,000원") == "no space left 3000ㅇㅜㅓㄴ")
    }

    @Test func foldsWidthAndCase() { #expect(keys("ＡＢＣ　１２３ Docker") == "abc 123 docker") }

    @Test func remembersWhereEachLetterCameFrom() {
        let text = "총 3,000원! no space left"
        let scalars = Array(text.unicodeScalars)
        let prepared = SearchText(text)
        #expect(zip(prepared.scalars, prepared.origin).allSatisfy { $0 == " " || $0 == scalars[Int($1)] })
    }

    @Test func emptyAndSymbolsOnly() {
        #expect(SearchText("").scalars.isEmpty)
        #expect(SearchText(" -!?… ").scalars.isEmpty)
    }
}

@Suite struct TypoTests {
    private func distance(_ word: String, _ text: String, allowing limit: Int = 2) -> Int? {
        let word = SearchText(word).keys().scalars
        let text = SearchText(text).keys().scalars
        return Typo.closest(to: word, in: text, allowing: limit)?.distance
    }

    @Test func countsKeystrokes() {
        #expect(distance("환률", "오늘의 환율 정보") == 1)
        #expect(distance("김치찌게", "묵은지 김치찌개 레시피") == 1)
        #expect(distance("confilct", "merge conflict in main") == 1)
        #expect(distance("영수증", "영수증") == 0)
        #expect(distance("영수증", "전혀 다른 말", allowing: 1) == nil)
    }

    @Test(arguments: [("배포", 0), ("환불", 1), ("모니터", 1), ("와이파이", 2), ("비밀번호", 2), ("pool", 0), ("merge", 1), ("connection", 2), ("104477812", 0), ("PG-4102", 0)])
    func longerWordsAllowMoreMistakes(_ word: String, _ allowed: Int) {
        #expect(Typo.allowed(for: SearchText(word).keys().scalars) == allowed)
    }

    /// 고친 단어를 화면에 보여주므로, 색인에서 찾은 조각이 온전한 글자여야 한다.
    @Test(arguments: [("김치찌게", "묵은지 김치찌개 레시피", "김치찌개"), ("모니커", "27인치 모니터 추천", "모니터"), ("confilct", "a merge conflict here", "conflict")])
    func findsThePieceItself(_ typed: String, _ text: String, _ expected: String) throws {
        let word = SearchText(typed).keys().scalars
        let keys = SearchText(text).keys()
        let near = try #require(Typo.closest(to: word, in: keys.scalars, allowing: 2))
        #expect(near.ranges.map { String(scalars: Hangul.compose(Array(keys.scalars[keys.wholeLetters(around: $0)]))) }.contains(expected))
    }
}
