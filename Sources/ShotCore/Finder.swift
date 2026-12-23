import Foundation

/// 검색어가 이미지와 어떻게 맞았는지.
public enum MatchKind: Sendable {
    /// 친 그대로 모든 단어가 있다.
    case asTyped
    /// 한/영 자판을 바꿔 읽으니 모든 단어가 있다.
    case otherLayout
    /// 비슷한 말로 고치니 있다.
    case corrected
    /// 단어 가운데 일부만 있다.
    case someWords
}

/// 검색 결과의 순서만 담는다. 이미지 정보는 `Library`가 채운다.
struct Findings {
    var ids: [Int64] = []
    var kind = MatchKind.asTyped
    /// 결과를 찾은 검색어. 자판을 바꿨거나 오타를 고쳤으면 친 것과 다르다.
    var reading = ""
    /// 표시할 단어(글쇠 단위).
    var words: [[Unicode.Scalar]] = []
    /// 친 단어 가운데 어느 이미지에도 없는 것.
    var missing: [String] = []

    func adding(_ more: Findings, upTo limit: Int) -> Findings {
        var result = self
        let known = Set(ids)
        result.ids = Array((ids + more.ids.filter { !known.contains($0) }).prefix(limit))
        result.words += more.words
        return result
    }
}

/// 검색 순서와 순위를 정한다.
///
/// 앞 단계에서 찾으면 뒤 단계는 하지 않는다. 친 그대로 → 자판 바꾸기 → 오타 고치기 → 일부 단어.
/// 한 단계 안에서는 더 그대로 맞은 것이 먼저다. 같으면 그 말이 많이 나온 것과 최근에 찍은 것이 앞에 온다.
struct Finder {
    typealias Scalar = Unicode.Scalar

    let database: Database
    var limit = 50
    /// 오타 고치기는 느린 편이라, 치는 중에는 끄고 잠깐 멈췄을 때 켠다.
    var correctsTypos = true

    /// 앞에서부터 이만큼까지만 원문과 맞춰 본다. "id"처럼 아무 데나 걸리는 짧은 검색어에서 오래 걸리지 않게 한다.
    private let checked = 2_000
    /// 오타를 고칠 때 비교할 이미지 수.
    private let candidates = 200
    /// 없는 단어가 이보다 많으면 고치지 않는다. 긴 글을 붙여 넣었을 때다.
    private let correctable = 3

    func find(_ text: String) throws -> Findings {
        let typed = text.precomposedStringWithCanonicalMapping
        let query = Query(typed), others = Hangul.otherReadings(of: typed).map(Query.init)

        // "ㄴ비"처럼 낱자가 섞인 말이 "팬 비"의 글자 중간에서만 맞았으면, 자판을 바꿔 제대로 맞는 것(sql)이 있는지 먼저 본다.
        let maySuitOtherLayout = typed.unicodeScalars.contains(where: Hangul.isLetter)
        var poor: Findings?
        func search(_ query: Query, _ kind: MatchKind, onlyIfWhole: Bool = false) throws -> Findings? {
            let (ids, closest) = try findAllWords(query)
            guard let closest, !onlyIfWhole || closest <= .words else { return nil }
            let found = Findings(ids: ids, kind: kind, reading: query.text, words: query.words)
            if closest < .loose || !maySuitOtherLayout { return found }
            poor = poor ?? found
            return nil
        }
        var found = try search(query, .asTyped)
        // 번호를 이음표로 나눠 쳤으면, 화면에 붙여 쓴 것도 함께 찾는다.
        if let joined = SearchText.joiningNumbers(in: typed), let more = try search(Query(joined), .asTyped) { found = found?.adding(more, upTo: limit) ?? more }
        if let found { return found }
        for other in others { if let found = try search(other, .otherLayout) { return found } }
        if let mixed = try readByWord(typed), let found = try search(Query(mixed.text), .otherLayout, onlyIfWhole: mixed.isUnsure) { return found }
        if let poor { return poor }
        guard correctsTypos else { return Findings() }

        var corrections: [[Scalar]: [[Scalar]]] = [:]
        for query in [query] + others {
            try correct(query, into: &corrections)
            let found = try findCorrected(query, corrections)
            if !found.ids.isEmpty { return found }
        }
        var some = try findSomeWords(query, corrections)
        some.missing = zip(query.typedWords, query.words).filter { corrections[$0.1]?.isEmpty == true }.map(\.0)
        return some
    }

    // MARK: 1, 2단계 — 모든 단어

    /// 찾은 것과, 그 가운데 가장 잘 맞은 정도.
    private func findAllWords(_ query: Query) throws -> (ids: [Int64], closest: Query.Closeness?) {
        guard let expression = try allWords(of: query) else { return ([], nil) }
        // 색인은 빈칸을 없애고 글쇠로 비교하므로 단어 사이에 걸쳐 맞은 것도 나온다. 원문과 맞춰 보고 나눈다.
        var groups = [[Int64]](repeating: [], count: Query.Closeness.allCases.count)
        for id in try ranked(matching: expression).prefix(checked) {
            try Task.checkCancellation()
            guard let text = try readableText(id) else { continue }
            groups[query.closeness(in: text).rawValue].append(id)
            // 더 잘 맞을 수는 없는 것으로 다 찼다. 단어가 하나면 이어져 있을 것이 없으므로 온전히 있는 것이 가장 좋은 것이다.
            if groups[(query.words.count > 1 ? Query.Closeness.phrase : .words).rawValue].count == limit { break }
        }
        return (Array(groups.joined().prefix(limit)), groups.firstIndex { !$0.isEmpty }.flatMap(Query.Closeness.init))
    }

    /// 단어마다 색인에 있는 쪽 자판으로 읽는다. "slack dkffla"도 "님차 알림"도 "slack 알림"이다.
    /// 두 글자짜리로 바꿔 읽은 것은 미덥지 않다. "먀"는 ai일 수 있지만, "쵸"를 cy로 읽고 cycle을 찾아 주면 안 된다.
    private func readByWord(_ text: String) throws -> (text: String, isUnsure: Bool)? {
        let words = text.split(whereSeparator: \.isWhitespace).prefix(Query.maximumWords).map(String.init)
        let read = try words.map { word in try Hangul.readings(ofWord: word).first { try exists(SearchText($0).keys().scalars) } ?? word }
        return read == words ? nil : (read.joined(separator: " "), zip(words, read).contains { $0 != $1 && $1.count < 3 })
    }

    // MARK: 3단계 — 오타

    /// 어디에도 없는 단어마다 색인에 있는 가장 비슷한 말을 찾는다. 없으면 빈 배열을 넣는다.
    private func correct(_ query: Query, into corrections: inout [[Scalar]: [[Scalar]]]) throws {
        let missing = try query.words.filter { try $0.count >= 3 && corrections[$0] == nil && !exists($0) }
        for word in missing { corrections[word] = missing.count > correctable ? [] : try similarWords(to: word) }
    }

    /// 없는 단어를 비슷한 말로 바꿔, 모든 단어가 있는 이미지를 찾는다.
    private func findCorrected(_ query: Query, _ corrections: [[Scalar]: [[Scalar]]]) throws -> Findings {
        var expressions: [String] = [], words: [[Scalar]] = [], reading: [String] = []
        var changed = false
        for (typed, word) in zip(query.typedWords, query.words) {
            if let similar = corrections[word] {
                guard let best = similar.first else { return Findings() }
                changed = true
                expressions.append(Self.or(similar.map(Self.quoted)))
                words += similar
                reading.append(String(scalars: Hangul.compose(best)))
            } else {
                if let expression = try expression(for: word) { expressions.append(expression) }
                words.append(word)
                reading.append(typed)
            }
        }
        guard changed else { return Findings() }
        // 화면에 "‘모니터’로 찾았습니다"라고 적으므로 그 말로 찾은 것이 먼저다. 다음으로 비슷한 말이 든 것은 그 뒤에 둔다.
        let best = try findAllWords(Query(pieces: reading)).ids, known = Set(best)
        let others = try ranked(matching: Self.and(expressions)).filter { !known.contains($0) }
        guard let first = best.first ?? others.first else { return Findings() }
        if best.isEmpty {
            // 그 말로는 모든 단어가 맞는 것이 없다. 첫 결과에 정말로 있는 말을 적는다.
            let keys = SearchText(document: try readableText(first) ?? "").keys().scalars
            for (place, word) in query.words.enumerated() {
                if let present = corrections[word]?.first(where: { keys.contains(part: $0) }) { reading[place] = String(scalars: Hangul.compose(present)) }
            }
        }
        return Findings(ids: Array((best + others).prefix(limit)), kind: .corrected, reading: reading.joined(separator: " "), words: words)
    }

    private func similarWords(to word: [Scalar]) throws -> [[Scalar]] {
        let allowed = Typo.allowed(for: word)
        guard allowed > 0 else { return [] }
        let pieces = Set((0...(word.count - 3)).map { Array(word[$0..<($0 + 3)]) })
        let expression = Self.or(pieces.map(Self.quoted).sorted())
        var best = allowed
        var found: [[Scalar]: Int] = [:]
        let ids = try database.rows("SELECT rowid FROM words WHERE words MATCH ?1 ORDER BY rank LIMIT ?2", [.text(expression), .integer(Int64(candidates))]) { $0.integer(0) }
        for id in ids {
            try Task.checkCancellation()
            guard let text = try readableText(id) else { continue }
            // 숫자가 든 말은 고치지 않으므로, 붙여 쓴 번호를 덧붙인 것은 볼 필요가 없다.
            let prepared = SearchText(text).keys()
            guard let near = Typo.closest(to: word, in: prepared, allowing: best) else { continue }
            if near.distance < best { best = near.distance; found = [:] }
            for range in near.ranges {
                // 글자 하나가 반만 맞은 것("문어"와 "문의")은 전체를 비교하면 한 글쇠보다 더 다르다.
                // 받침 뒤에 ㅡ만 더 있는 것("케익"과 "케이크")은 같은 말을 다르게 적은 것이다.
                let whole = prepared.wholeLetters(around: range), rest = prepared.scalars[range.upperBound..<whole.upperBound]
                guard whole.lowerBound == range.lowerBound, rest.isEmpty || rest.elementsEqual(["ㅡ"]), !prepared.straddlesWords(whole) else { continue }
                // 단어가 시작하는 곳에서 찾은 것을 더 믿는다.
                found[Array(prepared.scalars[whole]), default: 0] += prepared.startsWord(at: whole.lowerBound) ? 10 : 1
            }
        }
        // 똑같이 자주 나오면 긴 쪽이다. "케이크"가 있는 곳에는 언제나 "케이"도 있다.
        func isBetter(_ a: (key: [Scalar], value: Int), _ b: (key: [Scalar], value: Int)) -> Bool {
            (b.value, b.key.count, String(scalars: a.key)) < (a.value, a.key.count, String(scalars: b.key))
        }
        return found.filter { $0.key.count >= 3 }.sorted(by: isBetter).prefix(5).map(\.key)
    }

    // MARK: 4단계 — 일부 단어

    /// 고친 단어도 함께 찾는다. "모니커 중고"에서 중고가 없어도 모니터는 보여준다.
    /// 가장 많은 단어가 맞은 것만 준다. 두 단어가 맞은 것이 있으면 한 단어만 맞은 것은 보여주지 않는다.
    private func findSomeWords(_ query: Query, _ corrections: [[Scalar]: [[Scalar]]]) throws -> Findings {
        guard query.words.count > 1 else { return Findings() }
        let choices = query.words.filter { $0.count >= 3 }.map { corrections[$0] ?? [$0] }.filter { !$0.isEmpty }
        guard !choices.isEmpty else { return Findings() }
        let words = choices.flatMap(\.self)
        let order = try ranked(matching: Self.or(words.map(Self.quoted)))
        // 원문과 맞춰 보는 일이 느리다. 색인으로 센 단어가 많은 것부터 보고, 더 나은 것이 나올 수 없으면 멈춘다.
        var most: [Int64: Int] = [:]
        for choice in choices { for id in try matching(Self.or(choice.map(Self.quoted))) { most[id, default: 0] += 1 } }
        let places = order.indices.sorted { (most[order[$1]] ?? 0, $0) < (most[order[$0]] ?? 0, $1) }
        var best = 1
        var found: [Int] = []
        for place in places.prefix(checked) {
            try Task.checkCancellation()
            let possible = most[order[place]] ?? 0
            if possible < best || possible == best && found.count >= limit { break }
            let keys = SearchText(document: try readableText(order[place]) ?? "").keys()
            // "제주"가 "통제 중부"에 걸친 것처럼 글자 중간에서만 맞은 것은 세지 않는다.
            let count = choices.count { choice in choice.contains { keys.containsWholeLetters(of: $0) } }
            guard count >= best else { continue }
            if count > best { best = count; found = [] }
            found.append(place)
        }
        return Findings(ids: found.sorted().prefix(limit).map { order[$0] }, kind: .someWords, words: words)
    }

    // MARK: 색인

    /// 표현식에 맞는 이미지. 그 말이 많이 나온 순서와 최근 순서를 반씩 섞는다.
    ///
    /// 최근 순서만 쓰면 흔한 단어에서 정작 그 이야기를 하는 화면이 묻히고, 많이 나온 순서만 쓰면 방금 찍은 것이 묻힌다.
    private func ranked(matching expression: String) throws -> [Int64] {
        let found = try database.rows("SELECT shot.id, words.rank FROM words JOIN shot ON shot.id = words.rowid WHERE words MATCH ?1 ORDER BY shot.taken DESC",
                                      [.text(expression)]) { (id: $0.integer(0), rank: $0.real(1)) }
        func share(_ place: Int) -> Double { 1 / Double(20 + place) }
        var score = found.indices.map(share)
        for (place, index) in found.indices.sorted(by: { (found[$0].rank, $0) < (found[$1].rank, $1) }).enumerated() { score[index] += share(place) }
        return found.indices.sorted { (score[$1], $0) < (score[$0], $1) }.map { found[$0].id }
    }

    private func matching(_ expression: String) throws -> [Int64] {
        try database.rows("SELECT rowid FROM words WHERE words MATCH ?1", [.text(expression)]) { $0.integer(0) }
    }

    private func exists(_ word: [Scalar]) throws -> Bool {
        guard let expression = try expression(for: word) else { return false }
        return try !database.rows("SELECT 1 FROM words WHERE words MATCH ?1 LIMIT 1", [.text(expression)]) { $0.integer(0) }.isEmpty
    }

    private func readableText(_ id: Int64) throws -> String? {
        try database.rows("SELECT text FROM reading WHERE shot = ?1", [.integer(id)]) { $0.text(0) }.first ?? nil
    }

    // MARK: FTS5 표현식

    private static func quoted(_ keys: [Scalar]) -> String { "\"" + String(scalars: keys) + "\"" }
    private static func or(_ parts: [String]) -> String { parts.count == 1 ? parts[0] : parts.map { "(\($0))" }.joined(separator: " OR ") }
    private static func and(_ parts: [String]) -> String { parts.count == 1 ? parts[0] : parts.map { "(\($0))" }.joined(separator: " AND ") }

    /// 모든 단어가 있거나, 이어 붙인 전체가 있는 것.
    private func allWords(of query: Query) throws -> String? {
        var parts: [String] = []
        if query.joined.count >= 3 { parts.append(Self.quoted(query.joined)) }
        if query.words.count > 1 || query.joined.count < 3 {
            let expressions = try query.words.compactMap(expression)
            if !expressions.isEmpty { parts.append(Self.and(expressions)) }
        }
        return parts.isEmpty ? nil : Self.or(parts)
    }

    /// trigram 색인은 세 글자부터 찾는다. 글쇠가 두 개뿐이면, 색인에 있는 세 글자 가운데 그 둘로 시작하는 것을 모두 찾는다.
    /// 하나뿐이면 찾지 않고 nil을 준다.
    private func expression(for word: [Scalar]) throws -> String? {
        guard word.count == 2 else { return word.count > 2 ? Self.quoted(word) : nil }
        let start = String(scalars: word)
        let pieces = try database.rows("SELECT term FROM pieces WHERE term > ?1 AND term < ?2", [.text(start), .text(start + "\u{10FFFF}")]) { $0.text(0) ?? "" }
        return pieces.isEmpty ? Self.quoted(word + [" "]) : Self.or(pieces.map { "\"\($0)\"" })
    }
}

/// 다듬은 검색어.
struct Query {
    typealias Scalar = Unicode.Scalar

    let text: String
    /// 친 단어. `words`와 짝이 맞는다.
    let typedWords: [String]
    /// 단어마다 누른 글쇠.
    let words: [[Scalar]]
    /// 검색어 전체를 이어 붙인 글쇠. "요금 표"로 "요금표"를 찾을 때 쓴다.
    let joined: [Scalar]
    /// 이보다 많은 단어는 보지 않는다. 열두 단어가 모두 있는 화면이면 충분히 좁다.
    static let maximumWords = 12

    init(_ text: String) { self.init(text, pieces: text.split(whereSeparator: \.isWhitespace).map(String.init)) }

    /// 이미 나눈 단어로 만든다. "user_naem"을 고친 "user name"은 안에 빈칸이 있어도 한 단어다.
    init(pieces: [String]) { self.init(pieces.joined(separator: " "), pieces: pieces) }

    private init(_ text: String, pieces: [String]) {
        self.text = text
        let parts = pieces.prefix(Self.maximumWords).map { (typed: $0, keys: SearchText($0).keys().scalars) }.filter { !$0.keys.isEmpty }
        typedWords = parts.map(\.typed)
        words = parts.map(\.keys)
        joined = SearchText(text).keys().scalars
    }

    /// 글쇠 하나로는 찾지 않는다. 한글은 첫 글쇠가 늘 낱자라서, 찾으면 목록이 한 번 비었다가 돌아온다.
    var isTooShort: Bool { words.allSatisfy { $0.count < 2 } }

    enum Closeness: Int, CaseIterable, Comparable {
        /// 여러 단어가 친 순서대로 이어져 있다. 띄어쓰기는 달라도 된다.
        case phrase
        /// 단어마다 온전히 있다. 떨어져 있어도 된다.
        case words
        /// 단어 안쪽에 있거나("위내시경"의 "내시경"), 빈칸을 사이에 두었거나("제 주소"의 "제주"), 영어 단어의 앞부분이다.
        case inside
        /// 끝 글자를 덜 친 것으로 보면 맞는다("요그"와 "요금").
        case unfinished
        /// 두 단어에 걸쳐 있거나("아버지 도착"의 "지도"), 영어 단어의 중간이다("video"의 "id").
        case loose

        static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
    }

    func closeness(in text: String) -> Closeness {
        let keys = SearchText(document: text).keys()
        if words.count > 1, Self.place(of: joined, in: keys) < .loose { return .phrase }
        var worst = Closeness.words
        for word in words where worst < .loose {
            // 방금 치기 시작한 단어("요금 ㅍ")는 보지 않는다. 글쇠 하나로 순서가 흔들렸다가 돌아오지 않게 한다.
            if word.count == 1, Hangul.isHangul(word[0]) { continue }
            worst = max(worst, Self.place(of: word, in: keys))
        }
        return worst
    }

    /// `word`가 있는 곳 가운데 가장 좋은 자리.
    private static func place(of word: [Scalar], in text: SearchText) -> Closeness {
        guard let first = word.first, let last = word.last else { return .loose }
        var best = Closeness.loose
        var start = 0
        // 같은 글자에서 나온 글쇠는 위치가 같고, 원문에서 떨어져 있던 글자는 위치가 건너뛴다.
        func distance(before index: Int) -> Int32 {
            index == 0 || index == text.scalars.count ? .max : text.origin[index] - text.origin[index - 1]
        }
        while best > .words, let range = text.scalars.firstRange(of: word, from: start) {
            start = range.lowerBound + 1
            let (before, after) = (distance(before: range.lowerBound), distance(before: range.upperBound))
            guard before > 0 else { continue }
            let opensWord = before > 1 || kind(text.scalars[range.lowerBound - 1]) != kind(first)
            if kind(last) == .hangul {
                // 한글은 뒤에 조사가 붙으므로 단어의 끝은 보지 않는다. "요금이"도 "요금"이다.
                let isSplit = range.dropFirst().contains { distance(before: $0) > 1 }
                if opensWord { best = min(best, after == 0 ? .unfinished : isSplit ? .inside : .words) }
                else if after > 0, !isSplit { best = min(best, .inside) }
            } else if opensWord {
                best = min(best, after > 1 || kind(text.scalars[range.upperBound]) != kind(last) ? .words : .inside)
            }
        }
        return best
    }

    private enum Kind { case hangul, digit, letter, space }
    private static func kind(_ scalar: Scalar) -> Kind {
        switch scalar.value {
        case 0x20: .space
        case 0x30...0x39: .digit
        default: Hangul.isHangul(scalar) ? .hangul : .letter
        }
    }
}

/// 글쇠를 몇 개 잘못 눌렀는지로 비슷한 말을 찾는다.
enum Typo {
    typealias Scalar = Unicode.Scalar

    /// 몇 개까지 틀려도 되는지. 짧은 단어는 하나만 바꿔도 전혀 다른 단어가 되어서 고치지 않는다.
    /// 숫자가 든 것도 고치지 않는다. 주문번호나 금액을 찾는 사람에게 다른 번호를 보여주면 안 된다.
    static func allowed(for word: [Scalar]) -> Int {
        if word.contains(where: { $0.properties.numericType != nil }) { return 0 }
        return word.count < 5 ? 0 : word.count < 9 ? 1 : 2
    }

    /// 바꿔 누를 만한 두 글쇠. 자판에서 붙어 있거나, Shift만 다르거나, 소리가 비슷하다.
    private static let confusable: [Scalar: Set<Scalar>] = {
        var result: [Scalar: Set<Scalar>] = [:]
        func pair(_ a: Scalar, _ b: Scalar) { result[a, default: []].insert(b); result[b, default: []].insert(a) }
        for keyboard in [["qwertyuiop", "asdfghjkl", "zxcvbnm"], ["ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔ", "ㅁㄴㅇㄹㅎㅗㅓㅏㅣ", "ㅋㅌㅊㅍㅠㅜㅡ"]] {
            let rows = keyboard.map { Array($0.unicodeScalars) }
            for row in rows { for (a, b) in zip(row, row.dropFirst()) { pair(a, b) } }
            // 아랫줄의 글쇠는 윗줄의 두 글쇠 사이에 있다.
            for (upper, lower) in zip(rows, rows.dropFirst()) { for (place, key) in lower.enumerated() { pair(key, upper[place]); pair(key, upper[place + 1]) } }
        }
        for sounds in ["ㄱㄲㅋ", "ㄷㄸㅌ", "ㅂㅃㅍ", "ㅈㅉㅊ", "ㅅㅆ", "ㅇㅎ", "ㅐㅔㅒㅖ", "ㅔㅡ", "ㅑㅛ", "aeiouy", "csz", "ck"] {
            for a in sounds.unicodeScalars { for b in sounds.unicodeScalars where a != b { pair(a, b) } }
        }
        return result
    }()
    /// 받침에서는 모두 같은 소리가 난다("꼿"과 "꽃"). 첫소리에서는 다르다("계단"과 "계산").
    private static let sameAsFinal: Set<Scalar> = ["ㅅ", "ㅆ", "ㄷ", "ㅈ", "ㅊ", "ㅌ"]
    private static func isFinal(_ index: Int, in keys: [Scalar]) -> Bool { index + 1 == keys.count || !Hangul.isVowel(keys[index + 1]) }

    /// 하나 더 들어갈 만한 글쇠. 옆 글쇠와 함께 눌렸거나("모니터ㅓ"), 있으나 없으나 비슷하게 들린다("설겆이"와 "설거지", "역활"과 "역할").
    private static func isLikelyExtra(_ index: Int, in word: [Scalar]) -> Bool {
        let key = word[index]
        return key == "ㅇ" && index > 0 && Hangul.isConsonant(word[index - 1]) || [index - 1, index + 1].contains { side in
            guard word.indices.contains(side) else { return false }
            return word[side] == key || confusable[key]?.contains(word[side]) == true || Hangul.isVowel(key) && Hangul.isVowel(word[side])
        }
    }

    /// `text`에서 `word`와 가장 비슷한 부분들. 바꾸기, 빼기, 넣기, 이웃한 두 글쇠의 순서 바꾸기를 한 번으로 센다.
    /// 짧은 단어는 한 글쇠만 달라도 다른 말일 때가 많다("여름"과 "이름", "와인"과 "와이"). 그럴 만한 실수가 아니면 두 번으로 센다.
    static func closest(to word: [Scalar], in prepared: SearchText, allowing limit: Int) -> (distance: Int, ranges: [Range<Int>])? {
        let text = prepared.scalars, length = word.count, isShort = length < 9
        guard length > 0, !text.isEmpty else { return nil }
        let tooFar = limit + 1
        let extra = word.indices.map { isShort && !isLikelyExtra($0, in: word) ? 2 : 1 }
        let skipped = extra.reduce(into: [0]) { $0.append($0[$0.count - 1] + $1) }

        // 단어나 글자가 시작하는 곳에서만 맞추기 시작한다. 그러지 않으면 앞 글자의 받침을 끌고 들어온다.
        func canStart(at index: Int) -> Bool {
            let scalar = text[index]
            if Hangul.isConsonant(scalar) { return index + 1 < text.count && Hangul.isVowel(text[index + 1]) }
            if Hangul.isVowel(scalar) { return false }
            return scalar != " " && (prepared.startsWord(at: index) || Hangul.isLetter(text[index - 1]))
        }

        // 세 줄만 들고 계산한다. 값과 함께 맞추기 시작한 위치도 옮긴다.
        var older = (cost: [Int](repeating: tooFar, count: length + 1), start: [Int](repeating: 0, count: length + 1))
        var previous = older
        var current = older
        var best = tooFar
        var found: [Range<Int>] = []

        for column in text.indices {
            // 여기서 시작할 수 있으면, 앞줄은 글을 하나도 쓰지 않고 단어의 앞 글쇠만 건너뛴 상태가 된다.
            if canStart(at: column) { for row in 0...length where skipped[row] < previous.cost[row] { previous.cost[row] = skipped[row]; previous.start[row] = column } }
            current.cost[0] = previous.cost[0] + 1
            current.start[0] = previous.start[0]
            for row in 1...length {
                let typed = word[row - 1], other = text[column]
                var cost = previous.cost[row - 1], start = previous.start[row - 1]
                if typed != other {
                    // 이미 한도를 넘은 자리에서는 따지지 않는다. 가장 많이 도는 곳이다.
                    let isLikely = !isShort || cost >= limit || confusable[typed]?.contains(other) == true
                        || sameAsFinal.contains(typed) && sameAsFinal.contains(other) && isFinal(row - 1, in: word) && isFinal(column, in: text)
                    cost += isLikely ? 1 : 2
                }
                if previous.cost[row] + 1 < cost { cost = previous.cost[row] + 1; start = previous.start[row] }
                if current.cost[row - 1] + extra[row - 1] < cost { cost = current.cost[row - 1] + extra[row - 1]; start = current.start[row - 1] }
                if row > 1, column > 0, word[row - 1] == text[column - 1], word[row - 2] == text[column], older.cost[row - 2] + 1 < cost {
                    cost = older.cost[row - 2] + 1
                    start = older.start[row - 2]
                }
                current.cost[row] = cost
                current.start[row] = start
            }
            let cost = current.cost[length], start = current.start[length]
            // 빈칸으로 끝나는 말은 없다. 빈칸 앞에서 끝낸 것보다 나을 수도 없다.
            if text[column] == " " {
            } else if cost < best {
                best = cost
                found = start <= column ? [start..<(column + 1)] : []
            } else if cost == best, best <= limit, found.count < 8, start <= column {
                found.append(start..<(column + 1))
            }
            (older, previous, current) = (previous, current, older)
        }
        return best <= limit ? (best, found) : nil
    }
}
