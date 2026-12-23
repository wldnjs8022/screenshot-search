import Foundation
import Testing
@testable import ShotCore

private func stamp(_ path: String, file: Int64, modified: Double = 1, taken: Double? = nil, cloud: Bool = false) -> FileStamp {
    FileStamp(path: path, file: file, size: 10, modified: modified, taken: taken ?? Double(file), isOnlyInCloud: cloud)
}

private func reading(_ lines: String...) -> Reading {
    Reading(width: 100, height: 100, lines: lines.enumerated().map { TextLine(text: $1, box: Box(x: 0, y: Double($0) * 20, width: 90, height: 18)) })
}

/// 글자를 정해 준 이미지들로 라이브러리를 만든다. 뒤에 온 것이 더 최근이다.
private func makeLibrary(_ texts: [String]) async throws -> (Library, Int64) {
    let library = try Library(at: nil)
    let folder = try await library.addFolder(URL(filePath: "/가짜/폴더", directoryHint: .isDirectory)).id
    try await library.reconcile(folder: folder, with: texts.indices.map { stamp("\($0).png", file: Int64($0 + 1)) })
    while let job = try await library.nextJob() {
        let number = Int(job.url.deletingPathExtension().lastPathComponent)!
        try await library.save(Reading(width: 100, height: 100, lines: texts[number].split(separator: "\n").enumerated().map {
            TextLine(text: String($1), box: Box(x: 0, y: Double($0) * 20, width: 90, height: 18))
        }), for: job)
    }
    return (library, folder)
}

private func names(_ results: SearchResults) -> [String] { results.results.map { $0.shot.url.deletingPathExtension().lastPathComponent } }
private func marks(_ results: SearchResults) -> [String] { results.results.flatMap { result in result.highlights.map { String(result.shot.lines[$0.line].text[$0.range]) } } }

@Suite struct SearchTests {
    @Test func findsTwoSyllableWords() async throws {
        let (library, _) = try await makeLibrary(["환불 안내", "배송 조회"])
        #expect(names(try await library.search("환불")) == ["0"])
        // "환"과 "회"를 치는 도중에는 화면에 "호"가 보인다.
        #expect(Set(names(try await library.search("호"))) == ["0", "1"])
        #expect(names(try await library.search("코")) == [])
        #expect(names(try await library.search("배")) == ["1"])
    }

    struct Order: Sendable { let query: String, texts: [String], order: [String] }
    static let orders: [Order] = [
        Order(query: "지도", texts: ["지도 보기", "약도와지도", "아버지 도착"], order: ["0", "1", "2"]),
        Order(query: "제주", texts: ["제주 여행", "제 주소는 여기"], order: ["0", "1"]),
        Order(query: "요금", texts: ["요금이 올랐습니다", "요금", "통신요금 안내"], order: ["1", "0", "2"]),
        Order(query: "요그", texts: ["요그르트", "요금 안내", "나요 그래"], order: ["0", "1", "2"]),
        Order(query: "요금 표", texts: ["표와 요금", "요금표", "요금 표시"], order: ["2", "1", "0"]),
        Order(query: "요금 ㅍ", texts: ["요금", "요금 표", "요금 안내"], order: ["1", "2", "0"]),
        Order(query: "id", texts: ["ID 입력", "idea note", "video"], order: ["0", "1", "2"]),
        Order(query: "ai", texts: ["AI를 쓴다", "email", "AI2"], order: ["2", "0", "1"]),
        Order(query: "404", texts: ["404 Not Found", "14045", "4040"], order: ["0", "2"]),
    ]

    /// 맞은 정도가 순서를 정하고, 같으면 최근 것이 먼저다. 뒤에 온 것이 더 최근이다.
    @Test(arguments: orders) func closerMatchesComeFirst(_ expected: Order) async throws {
        let (library, _) = try await makeLibrary(expected.texts)
        #expect(Array(names(try await library.search(expected.query)).prefix(expected.order.count)) == expected.order)
    }

    @Test func amongEqualMatchesTheNewestComesFirst() async throws {
        let (library, _) = try await makeLibrary(["요금 안내", "요금", "요금 요금 요금"])
        #expect(names(try await library.search("요금")) == ["2", "1", "0"])
    }

    @Test func someWordsShowsOnlyTheFullestMatches() async throws {
        let (library, _) = try await makeLibrary(["지하차도 통제 중부 지방", "제주 3박 4일 숙소", "제주 날씨", "호텔 숙소 제주 바다"])
        let found = try await library.search("제주 숙소 렌터카비")
        #expect(found.kind == .someWords && found.missing == ["렌터카비"])
        #expect(names(found) == ["3", "1"], "한 단어만 맞는 2번과, 글자 중간에 걸친 0번은 나오지 않는다")
        // 빈칸 뒤의 영어 단어도 온전한 단어로 본다.
        let (english, _) = try await makeLibrary(["DB connection pool 설정", "connection timed out"])
        #expect(names(try await english.search("connection pppl")) == ["1", "0"])
    }

    /// "있는 문서"의 "는문"은 말이 아니다. 논문을 찾는 사람에게 "는문"으로 찾았다고 하면 안 된다.
    @Test func correctionsDoNotJoinTwoWords() async throws {
        let (library, _) = try await makeLibrary(["밑에 있는 문서를 보세요", "김치찌개 레시피"])
        #expect(try await library.search("논문").results.isEmpty)
        #expect(try await library.search("김치찌게").reading == "김치찌개")
    }

    /// 글쇠가 한두 개인 단어도 검색어의 일부다. 한 글자짜리는 있는 것을 앞에 놓기만 한다.
    @Test func shortWordsCountToo() async throws {
        let (library, _) = try await makeLibrary(["AI 서비스\n월 요금 안내", "요금 안내", "아이폰 5 케이스", "아이폰 15 케이스"])
        #expect(names(try await library.search("AI 요금")) == ["0"])
        #expect(names(try await library.search("아이폰 5")) == ["2", "3"])
        #expect(names(try await library.search("5 케이스")) == ["2", "3"])
    }

    /// 흔한 단어에서도, 그 말이 많이 나온 것과 방금 찍은 것이 모두 앞쪽에 보여야 한다.
    @Test func commonWordsShowBothTheMostRelevantAndTheNewest() async throws {
        var texts = (0..<300).map { "회의 메모 \($0) 그리고 다른 이야기가 길게 이어진다" }
        texts[40] = "환율 환율 환율"
        let (library, _) = try await makeLibrary(texts.enumerated().map { $0 == 40 ? $1 : $1 + " 환율" })
        let found = names(try await library.search("환율"))
        #expect(found.prefix(5).contains("40") && found.prefix(5).contains("299"))
        #expect(found.count == 50)
    }

    /// 긴 글을 붙여 넣어도 검색창이 멈추지 않는다.
    @Test func pastedTextIsCutShort() async throws {
        let (library, _) = try await makeLibrary((0..<300).map { "가 나 다 라 마 바 사 \($0) 아주 긴 글의 한 부분입니다" })
        let long = String(repeating: "가 나 다 없는단어 처음보는말 ", count: 300)
        let elapsed = try await ContinuousClock().measure { _ = try await library.search(long) }
        #expect(elapsed < .seconds(1), "\(elapsed)")
    }

    @Test func oneKeyKeepsTheRecentList() async throws {
        let (library, _) = try await makeLibrary(["하나", "둘"])
        for query in ["ㅎ", "h", "1", "ㅎ ㄷ"] { #expect(names(try await library.search(query)) == ["1", "0"]) }
        #expect(names(try await library.search("하")) == ["0"])
    }

    /// 주문번호나 금액을 찾는 사람에게 다른 번호를 보여주면 안 된다.
    @Test func findsOtherSpellings() async throws {
        let (library, _) = try await makeLibrary(["Wi-Fi 설정", "모델 GPT-4 사용", "메모리 16 GB", "전화 010-1234-5678", "계좌 110-987-654321", "JR東日本 노선", "2026.12.22 회의"])
        for (query, expected) in [("wifi", "0"), ("wi-fi", "0"), ("wi fi", "0"), ("gpt4", "1"), ("gpt 4", "1"), ("gpt-4", "1"), ("16gb", "2"), ("01012345678", "3"), ("1234-5678", "3"),
                                  ("010 1234", "3"), ("110987654321", "4"), ("jr", "5"), ("東日", "5"), ("2026-12-22", "6"), ("2026/12/22", "6")] {
            let found = try await library.search(query, correctingTypos: false)
            #expect(names(found) == [expected] && found.kind == .asTyped, "\(query)")
            #expect(!(found.results.first?.highlights.isEmpty ?? true), "\(query)가 어디에 있는지 표시한다")
        }
    }

    /// 이음표로 나눠 쳐도 화면에 붙여 쓴 번호를 찾는다. 나눠 쓴 화면도 함께 나온다. 짧은 숫자는 붙이지 않는다.
    @Test func findsNumbersWrittenTogether() async throws {
        let (library, _) = try await makeLibrary(["전화 01012345678", "연락처 010-1234-5678", "계좌 110123456789", "3.5 버전", "35 버전", "전화 010 1234 5678"])
        for (query, expected) in [("010-1234-5678", ["0", "1", "5"]), ("010.1234.5678", ["0", "1", "5"]), ("계좌 110-123-456789", ["2"]), ("3.5", ["3"]), ("010-1234", ["0", "1", "5"])] {
            let found = try await library.search(query, correctingTypos: false)
            #expect(Set(names(found)) == Set(expected) && found.kind == .asTyped, "\(query) → \(names(found))")
            #expect(found.results.allSatisfy { !$0.highlights.isEmpty }, "\(query)")
        }
    }

    /// 한/영 자판이 섞인 검색어와, 우연히 온전한 한글이 된 영어 단어.
    @Test func readsEachWordOnItsOwnKeyboard() async throws {
        let (library, _) = try await makeLibrary(["slack 알림 설정", "git push 오류", "disk 용량 부족", "sql 문법", "팬 비교", "요금 안내", "AI 서비스", "DB 연결"])
        for (query, reading, expected) in [("slack dkffla", "slack 알림", "0"), ("님차 알림", "slack 알림", "0"), ("햣", "git", "1"), ("햣 오류", "git 오류", "1"), ("야나", "disk", "2"),
                                           ("야나 용량", "disk 용량", "2"), ("ㄴ비", "sql", "3"), ("DYRMA", "요금", "5"),
                                           ("먀", "ai", "6"), ("먀 서비스", "ai 서비스", "6"), ("유 연결", "db 연결", "7")] {
            let found = try await library.search(query)
            #expect(names(found).first == expected && found.reading == reading && found.kind == .otherLayout, "\(query) → \(found.reading ?? "그대로") \(names(found))")
        }
        // 색인에 있는 말은 그대로 읽는다.
        #expect(try await library.search("팬 비").kind == .asTyped)
        // "요금 표"를 잘못 친 "요금 쵸"를 "요금 cy"로 읽고 cycle이나 policy를 보여주지 않는다.
        let (other, _) = try await makeLibrary(["요금 billing cycle", "요금 policy 안내"])
        #expect(try await other.search("요금 쵸").kind != .otherLayout)
    }

    /// 화면에 없는 말을 비슷하게 생긴 다른 말로 바꾸지 않는다. 같은 말을 다르게 적은 것은 찾는다.
    @Test func correctsOnlyLikelySlips() async throws {
        let (library, _) = try await makeLibrary(["고객센터 문의", "이름과 주소", "바위 언덕", "당근 케이크", "꽃다발 주문", "모니터 추천", "separate files", "계산 결과", "내 자랑"])
        for query in ["문어", "여름", "가위", "계단", "사랑"] { #expect(try await library.search(query).results.isEmpty, "\(query)") }
        for (query, reading) in [("케익", "케이크"), ("꼿다발", "꽃다발"), ("모니커", "모니터"), ("seperate", "separate")] {
            let found = try await library.search(query)
            #expect(found.reading == reading, "\(query)")
        }
    }

    /// 첫 두 글쇠가 바뀐 말은 글의 맨 앞에서도 가운데에서도 고친다.
    @Test(arguments: [("ㅖㅇ약", "예약"), ("ㅗㅁ니터", "모니터"), ("ㅛㅇ금", "요금"), ("ㅗㅎㅏㄴ율", "환율"), ("ocnflict", "conflict"), ("ilcense", "license")])
    func correctsSwappedFirstKeys(_ typed: String, _ word: String) async throws {
        for text in ["\(word) 확인", "숙소 \(word) 확인", "새 소식\n\(word)"] {
            let (library, _) = try await makeLibrary([text, "배송 조회"])
            let found = try await library.search(typed)
            #expect(names(found) == ["0"], "\(text)")
            #expect(found.kind == .corrected && found.reading == word)
        }
    }

    /// 무엇으로 찾았다고 적은 말이 첫 결과에 정말로 있어야 한다.
    @Test func namesAWordThatIsThere() async throws {
        let (library, _) = try await makeLibrary(["모니터 추천", "모니터 세일", "모니터 받침대", "모니카 중고 앨범"])
        let found = try await library.search("모니커 중고")
        #expect(names(found) == ["3"] && found.reading == "모니카 중고")
        // 가장 비슷한 말로 찾은 것이 먼저고, 다른 비슷한 말이 든 것도 그 뒤에 보여준다.
        let all = try await library.search("모니커")
        #expect(all.reading == "모니터" && Set(names(all).prefix(3)) == ["0", "1", "2"] && names(all).last == "3")
    }

    @Test func numbersAreNeverCorrected() async throws {
        let (library, _) = try await makeLibrary(["주문번호 104477812", "결제 금액 1,234,500원"])
        #expect(try await library.search("104477813").results.isEmpty)
        #expect(try await library.search("1234600").results.isEmpty)
        #expect(names(try await library.search("1234500")) == ["1"])
        #expect(names(try await library.search("104,477,812")) == ["0"])
    }

    @Test func emptyQueryShowsRecentOnes() async throws {
        let (library, _) = try await makeLibrary(["하나", "둘", "셋"])
        #expect(names(try await library.search("  ")) == ["2", "1", "0"])
        #expect(names(try await library.search("", limit: 1)) == ["2"])
    }

    @Test func saysWhenItReadTheQueryDifferently() async throws {
        let (library, _) = try await makeLibrary(["와이파이 비밀번호", "오늘의 환율"])
        let layout = try await library.search("dhkdlvkdl")
        #expect(names(layout) == ["0"] && layout.reading == "와이파이" && layout.kind == .otherLayout)
        let some = try await library.search("환률 정보")
        #expect(names(some) == ["1"] && some.kind == .someWords && some.missing == ["정보"])
        let exact = try await library.search("환율")
        #expect(exact.reading == nil && exact.kind == .asTyped)
        let corrected = try await library.search("오늘의 환률")
        #expect(corrected.reading == "오늘의 환율" && corrected.kind == .corrected)
        #expect(try await library.search("환률", correctingTypos: false).results.isEmpty)
        #expect(try await library.search("튕김").missing == ["튕김"])
    }

    @Test(arguments: ["\"", "'; DROP TABLE shot; --", "*", "AND OR NOT", "a\"b*", "(", "ㅇ", "…", String(repeating: "가나다라 ", count: 400)])
    func oddQueriesDoNotFail(_ query: String) async throws {
        let (library, _) = try await makeLibrary(["보통 글자 and or not", "a b"])
        _ = try await library.search(query)
    }

    /// ½은 "1 2"로 풀린다. 그런 글자로 끝나는 화면이 하나만 있어도 앱이 죽던 적이 있다.
    @Test(arguments: ["우유 ½", "½", "a ½", "½½", "1½ cup", "3 ¾", "a ℅", "①", "㈜", "5 ㎏"]) func charactersThatUnfoldStayInside(_ text: String) async throws {
        let (library, _) = try await makeLibrary([text])
        for query in ["1", "2", "12", "1 2", "½", "a 1 2", "우유 1 2", "3 4", "a 1", "c o", "주", "5 kg", "cup"] {
            for result in try await library.search(query).results {
                for mark in result.highlights { #expect(!result.shot.lines[mark.line].text[mark.range].isEmpty) }
            }
        }
        #expect(try await !library.search(text).results.isEmpty)
    }

    /// 글이 단어로 끝나고, 붙여 쓴 번호가 그 뒤에 덧붙은 화면. 고친 말이 끝의 빈칸까지 물고 가서 앱이 죽던 적이 있다.
    @Test(arguments: [("주문 확인\n대표전화 1588-1234\n오늘 배송완료", "주문 배송완료요", "주문 배송완료"),
                      ("010-1234-5678\n예금주 확인\n입금 비밀번호", "예금주 비밀번호가", "예금주 비밀번호"),
                      ("Server password reset\nUpdated 2026.12.22\nCheck your connection", "password connections", "password connection")])
    func correctedWordsEndWithALetter(_ text: String, _ query: String, _ reading: String) async throws {
        let (library, _) = try await makeLibrary([text])
        let found = try await library.search(query)
        #expect(found.kind == .corrected && found.reading == reading, "\(found.reading ?? "없음")")
        #expect(marks(found) == reading.split(separator: " ").map(String.init))
    }

    /// 어떤 화면에서 무엇을 어떻게 잘못 쳐도 죽지 않고, 결과마다 맞은 곳을 글 안에 표시한다.
    @Test(arguments: UInt64(1)...6) func randomSearchesStayInsideTheText(_ seed: UInt64) async throws {
        var dice = SplitMix(state: seed)
        let words = ["비밀번호", "배송완료", "예금주", "주문", "확인", "영업시간", "고객센터", "와이파이", "회의실 예약", "요금표", "김치찌개", "모니터", "케이크", "환율", "않습니다", "Wi-Fi", "GPT-4",
                     "README.md", "user_name", "password", "connection", "server", "invoice", "meeting", "AI", "16 GB"]
        let numbers = ["010-1234-5678", "1588-1234", "2026.12.22", "110-123-456789", "1,234,500원", "3.5", "404"]
        let odd = ["½", "1½", "℅", "㎧", "ﷺ", "㈜", "①", "🙂", "é", "e\u{301}", "東京", "ㅋㅋ", "·", "…", "\u{200B}", "ＡＢ１２", "\u{1112}\u{1161}\u{11AB}"]
        let keys = Array("ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔㅁㄴㅇㄹㅎㅗㅓㅏㅣㅋㅌㅊㅍㅠㅜㅡqwertyuiopasdfghjklzxcvbnm".unicodeScalars)
        func pick<T>(_ list: [T]) -> T { list[Int.random(in: 0..<list.count, using: &dice)] }
        func chance(_ percent: Int) -> Bool { Int.random(in: 0..<100, using: &dice) < percent }
        func mistyped(_ word: String) -> String {
            var typed: [Unicode.Scalar] = []
            for scalar in word.precomposedStringWithCanonicalMapping.unicodeScalars { Hangul.forEachKey(of: scalar) { typed.append($0) } }
            for _ in 0..<(chance(70) ? 1 : 2) where !typed.isEmpty {
                let place = Int.random(in: 0..<typed.count, using: &dice)
                switch Int.random(in: 0..<5, using: &dice) {
                case 0: typed.remove(at: place)
                case 1: typed[place] = pick(keys)
                case 2: typed.insert(pick(keys), at: place)
                case 3: typed.swapAt(place, typed.count - 1)
                default: typed.append(pick(keys))
                }
            }
            return String(scalars: Hangul.compose(typed))
        }
        let screens = (0..<30).map { _ in
            (0..<Int.random(in: 1...10, using: &dice)).map { _ in (chance(65) ? pick(words) : chance(60) ? pick(numbers) : pick(odd)) + pick([" ", " ", "\n", "\n", "-", ".", "/", ""]) }.joined()
        }
        let (library, _) = try await makeLibrary(screens)
        for _ in 0..<400 {
            let there = pick(screens).split(whereSeparator: \.isWhitespace).map(String.init)
            guard let last = there.last else { continue }
            let query = (0..<Int.random(in: 1...3, using: &dice)).map { _ in
                let word = chance(40) ? last : pick(there)
                return chance(60) ? mistyped(word) : word
            }.joined(separator: " ")
            let found = try await library.search(query)
            if Query(query).isTooShort { continue }
            for result in found.results {
                #expect(!result.highlights.isEmpty, "[\(query)] \(result.shot.lines.map(\.text))")
                for mark in result.highlights { #expect(!result.shot.lines[mark.line].text[mark.range].isEmpty, "[\(query)]") }
            }
        }
    }

    @Test func marksWhatMatched() async throws {
        let (library, _) = try await makeLibrary(["오전 10시에 위내\n시경 검사\n요금 표를 보세요"])
        func marked(_ query: String) async throws -> [String] { marks(try await library.search(query)) }
        #expect(try await marked("위내시경") == ["위내", "시경"])
        #expect(try await marked("요금표") == ["요금 표"])
        #expect(try await marked("요금ㅍ") == ["요금 표"])
        #expect(try await marked("검사") == ["검사"])
    }

    /// 이어진 말이 있으면 그것만, 떨어져 있으면 단어마다 표시한다. 시계나 가격의 5까지 칠하지 않는다.
    @Test func marksThePhraseWhenItIsThere() async throws {
        let (library, _) = try await makeLibrary(["오후 3:45\n총 1,250개\n아이폰 5 케이스\n15,900원", "이 글은 이번 일정\n이 사진을 저장\n전화 010-1234-5678"])
        func marked(_ query: String) async throws -> [String] { marks(try await library.search(query)) }
        #expect(try await marked("아이폰 5") == ["아이폰 5"])
        #expect(try await marked("케이스 아이폰") == ["아이폰", "케이스"])
        #expect(try await marked("이 사진") == ["이 사진"])
        #expect(try await marked("01012345678") == ["010-1234-5678"])
        #expect(try await marked("1250") == ["1,250"])
    }
}

@Suite struct ReconcileTests {
    @Test func renamingKeepsTheText() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내"])
        try await library.reconcile(folder: folder, with: [stamp("새 이름.png", file: 1)])
        #expect(names(try await library.search("요금")) == ["새 이름"])
        #expect(try await library.counts().waiting == 0)
    }

    /// Finder에서 여러 장의 이름을 한꺼번에 바꾼 경우.
    @Test func renamingSeveralAtOnceKeepsTheTexts() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내", "배송 조회", "환불 규정"])
        try await library.reconcile(folder: folder, with: (1...3).map { stamp("여행 \($0).png", file: Int64($0)) })
        #expect(names(try await library.search("요금")) == ["여행 1"])
        #expect(names(try await library.search("환불")) == ["여행 3"])
        #expect(try await library.counts().waiting == 0)
    }

    /// 읽기 직전에 이름이 바뀌면 파일을 찾지 못해 포기하게 된다. 새 이름을 알면 다시 읽어야 한다.
    @Test func renamedJustBeforeReadingIsReadAgain() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        try await library.giveUp(on: try #require(try await library.nextJob()))
        #expect(try await library.nextJob() == nil)
        try await library.reconcile(folder: folder, with: [stamp("b.png", file: 1)])
        #expect(try await library.nextJob()?.url.lastPathComponent == "b.png")
    }

    @Test func swappingNamesKeepsBothTexts() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내", "배송 조회"])
        try await library.reconcile(folder: folder, with: [stamp("1.png", file: 1), stamp("0.png", file: 2)])
        // 같은 이름에 다른 파일이 왔으므로 다시 읽을 대상이 된다. 틀린 글자가 남아 있으면 안 된다.
        for (query, expected) in [("요금", "1"), ("배송", "0")] {
            let found = names(try await library.search(query))
            #expect(found.isEmpty || found == [expected])
        }
    }

    @Test func editingReadsAgainAndDeletingForgets() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내", "배송 조회"])
        #expect(try await library.reconcile(folder: folder, with: [stamp("0.png", file: 1), stamp("1.png", file: 2)]) == false)
        try await library.reconcile(folder: folder, with: [stamp("0.png", file: 1, modified: 2)])
        #expect(try await library.search("요금").results.isEmpty)
        #expect(try await library.search("배송").results.isEmpty)
        let counts = try await library.counts()
        #expect(counts.waiting == 1 && counts.total == 1)
    }

    @Test func fileThatIsOnlyInTheCloudIsNotRead() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, cloud: true)])
        #expect(try await library.nextJob() == nil)
        #expect(try await library.counts().onlyInCloud == 1)
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        #expect(try await library.nextJob() != nil)
    }

    @Test func givesUpAfterThreeAttempts() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        for _ in 1...Library.maximumAttempts { #expect(try await library.nextJob() != nil) }
        #expect(try await library.nextJob() == nil)
        #expect(try await library.counts().failed == 1)
        #expect(try await library.search("").results.map(\.shot.isUnreadable) == [true])
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, modified: 5)])
        #expect(try await library.nextJob() != nil)
    }

    /// 디스크가 꽉 찼을 때처럼 잠깐 생긴 문제로 포기한 이미지는 앱을 다시 켜면 읽힌다. 정말 깨진 이미지에 매달리지는 않는다.
    @Test func openingAgainTriesOnceMore() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        var library = try Library(at: file)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1), stamp("b.png", file: 2)])
        while let job = try await library.nextJob() { try await library.giveUp(on: job) }
        library = try Library(at: file)
        let first = try #require(try await library.nextJob()), second = try #require(try await library.nextJob())
        #expect(first != second)
        try await library.save(reading("요금 안내"), for: first)
        #expect(try await library.nextJob() == nil)
        let counts = try await library.counts()
        #expect(counts.read == 1 && counts.failed == 1)
    }

    @Test func lateResultForAChangedFileIsDropped() async throws {
        let library = try Library(at: nil)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        let job = try #require(try await library.nextJob())
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1, modified: 9)])
        try await library.save(reading("옛날 글자"), for: job)
        #expect(try await library.search("옛날").results.isEmpty)
        #expect(try await library.counts().waiting == 1)
    }

    /// 폴더를 옮기고 다시 골랐을 때. 새 폴더로 넣으면 읽어 둔 글자가 모두 사라지고 처음부터 다시 읽는다.
    @Test func movingAFolderKeepsItsTexts() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내", "배송 조회"])
        let place = URL(filePath: "/가짜/옮긴 곳", directoryHint: .isDirectory)
        try await library.moveFolder(folder, to: place)
        #expect(try await library.folders().map(\.path) == [place.path(percentEncoded: false)])
        #expect(try await library.search("요금").results.first?.shot.url == place.appending(path: "0.png"))
        #expect(try await !library.reconcile(folder: folder, with: [stamp("0.png", file: 1), stamp("1.png", file: 2)]), "파일이 같으면 바뀐 것이 없다")

        // 이미 목록에 있는 폴더로 옮기면 하나로 합친다.
        let other = try await library.addFolder(URL(filePath: "/가짜/다른 곳", directoryHint: .isDirectory))
        try await library.moveFolder(folder, to: other.url)
        #expect(try await library.folders() == [other])
        #expect(try await library.counts().total == 0)
    }

    /// 대소문자를 다르게 적거나 심볼릭 링크로 적은 같은 폴더를 또 넣으면, 같은 스크린샷이 두 번씩 나온다.
    @Test func theSameFolderWrittenDifferentlyIsOneFolder() async throws {
        let place = try TemporaryFolder(), files = FileManager.default, library = try Library(at: nil)
        try files.createDirectory(at: place.file("Shots"), withIntermediateDirectories: true)
        try files.createDirectory(at: place.file("다른 곳"), withIntermediateDirectories: true)
        try files.createSymbolicLink(at: place.file("link"), withDestinationURL: place.file("Shots"))
        let first = try await library.addFolder(place.file("Shots"))
        for name in ["shots", "link", "Shots/"] where files.fileExists(atPath: place.file(name).path) {
            #expect(try await library.addFolder(place.file(name)) == first, "\(name)")
        }
        try await library.addFolder(place.file("다른 곳"))
        #expect(try await library.folders().count == 2)
    }

    /// 앱이 두 개 켜져 있으면 둘이 같은 새 파일을 거의 동시에 넣는다.
    @Test func twoAtOnceDoNotStumble() async throws {
        let place = try TemporaryFolder(), first = try Library(at: place.file("library.sqlite")), second = try Library(at: place.file("library.sqlite"))
        let folder = try await first.addFolder(URL(filePath: "/가짜")).id
        for count in 1...60 {
            let stamps = (1...count).map { stamp("\($0).png", file: Int64($0)) }
            async let one = first.reconcile(folder: folder, with: stamps), two = second.reconcile(folder: folder, with: stamps)
            _ = try await (one, two)
        }
        #expect(try await first.counts().total == 60)
    }

    @Test func removingAFolderForgetsItsText() async throws {
        let (library, folder) = try await makeLibrary(["요금 안내"])
        try await library.removeFolder(folder)
        #expect(try await library.search("요금").results.isEmpty)
        #expect(try await library.counts().total == 0)
        // 훑는 사이에 뺀 폴더의 목록이 뒤늦게 온다.
        #expect(try await !library.reconcile(folder: folder, with: [stamp("a.png", file: 1)], on: "/"))
        #expect(try await library.counts().total == 0)
    }
}

@Suite struct PrivacyTests {
    /// 지운 글자가 디스크 어디에도 남지 않는지, 파일을 직접 열어 확인한다.
    ///
    /// 색인은 글자를 세 글쇠씩 잘라 저장하므로 단어 전체를 찾아서는 남은 것을 알 수 없다.
    /// 다른 곳에 나오지 않는 문자로 된 조각(ωжѯ)을 넣고, 지우기 전에는 있고 지운 뒤에는 없는지 본다.
    @Test(arguments: ["file", "edit", "folder", "all"]) func deletedTextIsGoneFromDisk(_ way: String) async throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: place) }
        let library = try Library(at: place.appending(path: "library.sqlite"))
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        var stamps = (1...40).map { stamp("\($0).png", file: Int64($0)) }
        try await library.reconcile(folder: folder, with: stamps)
        while let job = try await library.nextJob() {
            try await library.save(reading(job.url.lastPathComponent == "7.png" ? "비밀번호는호랑이 ωжѯ" : "평범한 글자 \(job.id)"), for: job)
        }
        func traces() throws -> [String] {
            let files = try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil).map { try Data(contentsOf: $0) }
            return ["호랑이", String(scalars: Hangul.keys(of: Array("호랑이".unicodeScalars))), "ωжѯ"].filter { trace in
                files.contains { $0.range(of: Data(trace.utf8)) != nil }
            }
        }
        #expect(try await library.search("호랑이").results.count == 1)
        #expect(try traces().count == 3, "지우기 전에는 세 가지가 모두 보여야 시험이 뜻이 있다")
        switch way {
        case "file": stamps.removeAll { $0.path == "7.png" }; try await library.reconcile(folder: folder, with: stamps)
        case "edit": stamps[6].modified = 2; try await library.reconcile(folder: folder, with: stamps)
        case "folder": try await library.removeFolder(folder)
        default: try await library.deleteEverything()
        }
        #expect(try await library.search("호랑이").results.isEmpty)
        #expect(try traces() == [])
    }

    /// SQLite는 쪽을 나눌 때 옮기고 남은 사본을 덮어쓰지 않는다. 짧은 글을 순서 없이 많이 넣으면 그런 사본이 생긴다.
    @Test(arguments: [60, 390]) func noOldCopiesStayBehind(deleting count: Int) async throws {
        let place = try TemporaryFolder(), library = try Library(at: place.file("library.sqlite"))
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        var dice = SplitMix(state: 1)
        let stamps = (1...400).map { stamp("\($0).png", file: Int64($0), taken: Double(Int.random(in: 0..<1_000, using: &dice))) }
        try await library.reconcile(folder: folder, with: stamps)
        while let job = try await library.nextJob() {
            let number = Int(job.url.deletingPathExtension().lastPathComponent)!
            let filler = (0..<Int.random(in: 5...60, using: &dice)).map { _ in "낱말\(Int.random(in: 0..<900, using: &dice))" }.joined(separator: " ")
            try await library.save(reading(number <= count ? "ωжѯ " + filler : filler), for: job)
        }
        try await library.reconcile(folder: folder, with: Array(stamps.dropFirst(count)))
        let left = try FileManager.default.contentsOfDirectory(at: place.url, includingPropertiesForKeys: nil).filter { try Data(contentsOf: $0).range(of: Data("ωжѯ".utf8)) != nil }
        #expect(left.map(\.lastPathComponent) == [])
        #expect(try await library.counts().read == 400 - count)
    }

    /// 지운 직후에 앱이 꺼져서 파일을 새로 쓰지 못했으면, 다음에 열 때 마저 한다.
    @Test func openingFinishesTheCleaning() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        var library: Library? = try Library(at: file)
        let folder = try await library!.addFolder(URL(filePath: "/가짜")).id
        try await library!.reconcile(folder: folder, with: [stamp("a.png", file: 1), stamp("b.png", file: 2)])
        while let job = try await library!.nextJob() { try await library!.save(reading(job.url.lastPathComponent == "a.png" ? "ωжѯ" : "요금 안내"), for: job) }
        library = nil
        func isLeft() throws -> Bool { try Data(contentsOf: file).range(of: Data("ωжѯ".utf8)) != nil }
        do {
            let raw = try Database(path: file.path(percentEncoded: false))
            try raw.execute("PRAGMA foreign_keys = ON; PRAGMA secure_delete = OFF; DELETE FROM shot WHERE path = 'a.png'; PRAGMA wal_checkpoint(TRUNCATE)")
        }
        #expect(try isLeft(), "열기 전에는 남아 있어야 시험이 뜻이 있다")
        library = try Library(at: file)
        #expect(try !isLeft())
        #expect(names(try await library!.search("요금")) == ["b"])
    }

    /// 글쇠 색인에서 한 장씩 지우면 한 장에 4ms쯤 걸린다. 몇천 장을 지우는 동안 검색이 멈추면 안 된다.
    @Test(arguments: ["files", "folder", "all"]) func deletingManyIsQuick(_ way: String) async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite"), library = try Library(at: file)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        let stamps = (1...500).map { stamp("\($0).png", file: Int64($0)) }
        try await library.reconcile(folder: folder, with: stamps)
        var dice = SplitMix(state: 3)
        while let job = try await library.nextJob() {
            let text = String(scalars: (0..<250).map { _ in Unicode.Scalar(UInt32.random(in: 0xAC00...0xD7A3, using: &dice))! })
            try await library.save(reading("요금 \(job.id)", text), for: job)
        }
        let time = try await ContinuousClock().measure {
            switch way {
            case "files": try await library.reconcile(folder: folder, with: Array(stamps.prefix(50)))
            case "folder": try await library.removeFolder(folder)
            default: try await library.deleteEverything()
            }
        }
        #expect(time < .seconds(1))
        #expect(try await library.search("요금", limit: 1_000).results.count == (way == "files" ? 50 : 0))
        // 색인 안의 앞뒤가 맞는지 SQLite에게 묻는다. 어긋났으면 오류가 난다.
        let raw = try Database(path: file.path(percentEncoded: false))
        try raw.execute("INSERT INTO words(words, rank) VALUES('integrity-check', 1)")
        #expect(try raw.rows("PRAGMA integrity_check") { $0.text(0) } == ["ok"])
        #expect(try raw.rows("SELECT v FROM words_config WHERE k = 'secure-delete'") { $0.integer(0) } == [1])
    }

    /// 많이 지울 때는 색인에 지웠다고 표시만 하고 다시 짠다. 표시만 남고 조각이 그대로면, 이어 붙여서 비밀번호를 읽을 수 있다.
    /// 남는지는 장수에 따라 다르다. 글마다 다른 두 글자를 넣어 두고, 지운 글의 것이 파일에 남았는지 바이트로 찾는다.
    @Test(arguments: [60, 220, 700], ["files", "folder", "all"]) func noPiecesStayInTheIndex(_ count: Int, _ way: String) async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite"), library = try Library(at: file)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        let stamps = (0..<count).map { stamp("\($0).png", file: Int64($0)) }
        // 색인은 앞 조각과 겹치는 앞부분을 줄여 적으므로, 첫 글자는 빼고 찾는다.
        func mark(_ number: Int) -> [Unicode.Scalar] { [0x4E00 + number, 0x6000 + number % 97, 0x7000 + number / 97].map { Unicode.Scalar($0)! } }
        func remaining() throws -> [Int] {
            let bytes = try Data(contentsOf: file)
            return (0..<count).filter { bytes.range(of: Data(String(scalars: mark($0).dropFirst()).utf8)) != nil }
        }
        try await library.reconcile(folder: folder, with: stamps)
        var dice = SplitMix(state: 1)
        while let job = try await library.nextJob() {
            let words = (0..<Int.random(in: 5...60, using: &dice)).map { _ in "낱말\(Int.random(in: 0..<900, using: &dice))" }
            try await library.save(reading(String(scalars: mark(Int(job.url.deletingPathExtension().lastPathComponent)!)) + " " + words.joined(separator: " ")), for: job)
        }
        try Database(path: file.path(percentEncoded: false)).execute("PRAGMA wal_checkpoint(TRUNCATE)")
        #expect(try remaining().count == count, "지우기 전에는 모두 보여야 시험이 뜻이 있다")
        switch way {
        case "files": try await library.reconcile(folder: folder, with: Array(stamps.prefix(count / 4)))
        case "folder": try await library.removeFolder(folder)
        default: try await library.deleteEverything()
        }
        #expect(try remaining() == (way == "files" ? Array(0..<(count / 4)) : []))
    }

    /// 색인이 깨져서 지울 수 없으면 빠져나갈 길이 없다. 그때도 "모두 지우기"는 되어야 한다.
    @Test func aDamagedIndexCanBeEmptied() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite"), path = file.path(percentEncoded: false)
        let library = try Library(at: file)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: (1...300).map { stamp("\($0).png", file: Int64($0)) })
        while let job = try await library.nextJob() { try await library.save(reading(String(repeating: "ωжѯ \(job.id) ", count: 200)), for: job) }
        // 앱이 켜져 있는 동안 디스크가 상했다. 글자가 든 쪽을 모두 0으로 바꾼다.
        let raw = try Database(path: path)
        try raw.execute("PRAGMA wal_checkpoint(TRUNCATE)")
        var bytes = try Data(contentsOf: file)
        for start in stride(from: 4_096 * 20, to: bytes.count, by: 4_096) { bytes.replaceSubrange(start..<min(start + 4_096, bytes.count), with: Data(count: min(4_096, bytes.count - start))) }
        let handle = try FileHandle(forWritingTo: file)
        try handle.write(contentsOf: bytes)
        try handle.close()
        try raw.execute("PRAGMA user_version = \(Library.version)")  // 다른 연결이 쓰면 라이브러리도 파일을 다시 읽는다.

        try await library.deleteEverything()
        #expect(try await library.counts().total == 0)
        #expect(try Data(contentsOf: file).range(of: Data("ωжѯ".utf8)) == nil)
        let again = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: again, with: [stamp("a.png", file: 1)])
        try await library.save(reading("요금 안내"), for: try #require(try await library.nextJob()))
        #expect(names(try await library.search("요금")) == ["a"])
        #expect(try FileManager.default.attributesOfItem(atPath: path)[.posixPermissions] as? Int == 0o600)
    }

    /// 다른 프로세스(명령줄 도구)가 읽는 중이면 그 자리에서는 못 비운다. 다음에 폴더를 훑을 때 비운다.
    @Test func deletedTextIsCleanedLaterWhenSomeoneIsReading() async throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: place) }
        let file = place.appending(path: "library.sqlite"), library = try Library(at: file, waiting: 100)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        try await library.save(reading("ωжѯ"), for: try #require(try await library.nextJob()))
        func isLeft() throws -> Bool {
            try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil).contains { try Data(contentsOf: $0).range(of: Data("ωжѯ".utf8)) != nil }
        }
        let other = try Database(path: file.path(percentEncoded: false))
        try other.execute("BEGIN")
        _ = try other.rows("SELECT count(*) FROM shot") { $0.integer(0) }
        try await library.reconcile(folder: folder, with: [])
        #expect(try isLeft(), "읽는 중에는 남는다")
        try other.execute("COMMIT")
        try await library.reconcile(folder: folder, with: [])
        #expect(try !isLeft())
    }

    @Test func saysSoWhenTextCouldNotBeRemoved() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        let library = try Library(at: file, waiting: 100)
        let folder = try await library.addFolder(URL(filePath: "/가짜")).id
        try await library.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        let other = try Database(path: file.path(percentEncoded: false))
        try other.execute("BEGIN")
        _ = try other.rows("SELECT count(*) FROM shot") { $0.integer(0) }
        await #expect(throws: DatabaseError.self) { try await library.deleteEverything() }
        try other.execute("COMMIT")
        try await library.deleteEverything()
    }

    /// 색인을 남의 폴더에 만들 때, 그 폴더를 통째로 백업에서 빼면 안 된다.
    @Test func doesNotExcludeSomeoneElsesFolderFromBackup() async throws {
        let place = try TemporaryFolder()
        try Data("논문".utf8).write(to: place.file("논문.txt"))
        _ = try Library(at: place.file("library.sqlite"))
        #expect(try place.url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup != true)
        #expect(try place.file("논문.txt").resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup != true)
    }

    @Test func onlyTheOwnerCanReadTheFiles() async throws {
        let place = FileManager.default.temporaryDirectory.appending(path: "shot-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: place) }
        let library = try Library(at: place.appending(path: "library.sqlite"))
        try await library.addFolder(URL(filePath: "/가짜"))
        for file in try FileManager.default.contentsOfDirectory(at: place, includingPropertiesForKeys: nil) {
            let mode = try FileManager.default.attributesOfItem(atPath: file.path(percentEncoded: false))[.posixPermissions] as? Int
            #expect(mode == 0o600, "\(file.lastPathComponent)")
        }
        #expect(try place.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }
}

@Suite struct OpeningTests {
    /// 색인을 지우고 새로 만들자고 할 때와, 색인은 멀쩡하니 기다리라고 할 때를 가른다.
    @Test func tellsAHopelessFileFromAPassingProblem() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite"), path = file.path(percentEncoded: false)
        func problem() throws -> DatabaseError { try #require(throws: DatabaseError.self) { try Library(at: file, waiting: 50) } }

        _ = try Library(at: file)
        let other = try Database(path: path)
        try other.execute("BEGIN IMMEDIATE")
        #expect(try !problem().isHopeless, "다른 프로그램이 쓰는 중")
        try other.execute("ROLLBACK; PRAGMA user_version = 99")
        #expect(try problem().isHopeless, "더 새로운 앱의 색인")
        try other.execute("PRAGMA user_version = \(Library.version); ALTER TABLE shot DROP COLUMN recipe")
        #expect(try problem().isHopeless, "모양이 다른 색인")

        Library.remove(at: file)
        #expect(try FileManager.default.contentsOfDirectory(atPath: place.url.path) == [])
        try Data(repeating: 7, count: 10_000).write(to: file)
        #expect(try problem().isHopeless, "색인이 아닌 파일")
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: path)
        #expect(try !problem().isHopeless, "열 수 없는 파일")
    }

    /// 가운데가 깨진 색인은 열 때 알아차린다. 모르고 지나가면 어떤 말은 찾다가 실패하고, 지우는 것은 늘 실패한다.
    @Test func noticesDamageInTheMiddle() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        var library: Library? = try Library(at: file)
        let folder = try await library!.addFolder(URL(filePath: "/가짜")).id
        try await library!.reconcile(folder: folder, with: (1...100).map { stamp("\($0).png", file: Int64($0)) })
        while let job = try await library!.nextJob() { try await library!.save(reading(String(repeating: "요금 \(job.id) ", count: 200)), for: job) }
        library = nil
        let size = try Data(contentsOf: file).count, handle = try FileHandle(forWritingTo: file)
        try handle.seek(toOffset: UInt64(size / 2 / 4_096 * 4_096))
        try handle.write(contentsOf: Data(count: 4_096))
        try handle.close()
        #expect(try #require(throws: DatabaseError.self) { try Library(at: file) }.isHopeless)
    }

    /// 다른 프로그램이 쓰는 중이면 기다린다. 바로 실패하면 멀쩡한 색인을 열 수 없다고 하게 된다.
    @Test func waitsForSomeoneWriting() throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        _ = try Library(at: file)
        nonisolated(unsafe) let other = try Database(path: file.path(percentEncoded: false))
        try other.execute("BEGIN IMMEDIATE")
        // 맥이 바빠도 제때 놓도록, 다른 시험과 나눠 쓰지 않는 스레드에서 한다.
        Thread.detachNewThread {
            Thread.sleep(forTimeInterval: 0.2)
            try? other.execute("COMMIT")
        }
        _ = try Library(at: file)
    }
}

@Suite struct VersionTests {
    /// 글자를 다듬는 규칙이 바뀌면 이미지를 다시 읽지 않고 색인만 새로 만든다.
    @Test func olderIndexIsRebuiltFromStoredText() async throws {
        let place = try TemporaryFolder(), file = place.file("library.sqlite")
        var library: Library? = try Library(at: file)
        let folder = try await library!.addFolder(URL(filePath: "/가짜")).id
        try await library!.reconcile(folder: folder, with: [stamp("a.png", file: 1)])
        try await library!.save(reading("요금 안내"), for: try #require(try await library!.nextJob()))
        library = nil
        let raw = try Database(path: file.path(percentEncoded: false))
        try raw.execute("DELETE FROM words; PRAGMA user_version = 0")
        #expect(names(try await Library(at: file).search("요금")) == ["a"])

        // 예전 앱이 많이 지우면서 색인에 남긴 조각도 없앤다.
        func hasTraces() throws -> Bool { try Data(contentsOf: file).range(of: Data("ωжѯ".utf8)) != nil }
        try raw.execute("""
            INSERT INTO words(words, rank) VALUES('secure-delete', 0);
            INSERT INTO words(rowid, keys) VALUES(99, 'ωжѯ');
            DELETE FROM words WHERE rowid = 99;
            PRAGMA user_version = \(Library.version - 1);
            VACUUM;
            PRAGMA wal_checkpoint(TRUNCATE);
            """)
        #expect(try hasTraces())
        #expect(names(try await Library(at: file).search("요금")) == ["a"])
        #expect(try !hasTraces())
        try raw.execute("PRAGMA user_version = 99")
        #expect(throws: DatabaseError.self) { try Library(at: file) }
    }
}
