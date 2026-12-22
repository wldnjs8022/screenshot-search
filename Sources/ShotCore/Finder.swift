import Foundation

/// 검색어가 이미지와 어떻게 맞았는지. 숫자가 작을수록 먼저 보여준다.
public enum MatchKind: Int, Sendable, Codable {
    /// 친 그대로 모든 단어가 있다.
    case asTyped = 1
    /// 한/영 자판을 바꿔 읽으니 모든 단어가 있다.
    case otherLayout = 2
    /// 비슷한 단어로 고치니 있다.
    case corrected = 3
    /// 단어 가운데 일부만 있다.
    case someWords = 4
}

public enum SortOrder: Sendable { case relevance, newest }

/// 검색 결과의 순서만 담는다. 이미지 정보는 `Library`가 채운다.
struct Findings {
    var hits: [(id: Int64, kind: MatchKind)] = []
    /// 결과를 찾은 검색어. 자판을 바꿨거나 오타를 고쳤으면 친 것과 다르다.
    var reading = ""
    /// 표시할 단어(글쇠 단위).
    var words: [[Unicode.Scalar]] = []
}

/// 검색 순서와 순위를 정한다.
///
/// 앞 단계에서 찾으면 뒤 단계는 하지 않는다. 친 그대로 → 자판 바꾸기 → 오타 고치기 → 일부 단어.
struct Finder {
    typealias Scalar = Unicode.Scalar

    let database: Database
    var limit = 50
    var order = SortOrder.relevance
    /// 오타 고치기는 느린 편이라, 치는 중에는 끄고 잠깐 멈췄을 때 켠다.
    var correctsTypos = true

    /// 원문과 다시 맞춰 볼 후보 수.
    private let checked = 200
    /// 오타를 고칠 때 비교할 이미지 수.
    private let candidates = 200

    func find(_ text: String) throws -> Findings {
        let typed = text.precomposedStringWithCanonicalMapping
        var readings: [(text: String, kind: MatchKind)] = [(typed, .asTyped)]
        if let hangul = Hangul.readAsHangul(typed) { readings.append((hangul, .otherLayout)) }
        if let latin = Hangul.readAsLatin(typed) { readings.append((latin, .otherLayout)) }

        for reading in readings {
            let query = Query(reading.text)
            let hits = try findAllWords(query)
            if !hits.isEmpty {
                return Findings(hits: hits.map { ($0, reading.kind) }, reading: reading.text, words: query.words)
            }
        }
        var corrections: [[Scalar]: [[Scalar]]] = [:]
        if correctsTypos {
            for reading in readings {
                let query = Query(reading.text)
                try correct(query, into: &corrections)
                let found = try findCorrected(query, corrections)
                if !found.hits.isEmpty { return found }
            }
        }
        for reading in readings {
            let found = try findSomeWords(Query(reading.text), corrections)
            if !found.hits.isEmpty { return found }
        }
        return Findings(reading: typed)
    }

    // MARK: 1, 2단계 — 모든 단어

    private func findAllWords(_ query: Query) throws -> [Int64] {
        guard let expression = query.allWords else { return [] }
        let ids = try match(expression, limit: checked)
        guard order == .relevance, ids.count > 1 else { return Array(ids.prefix(limit)) }
        // 색인은 빈칸을 없애고 자모로 비교하므로, 다른 단어 사이에 걸쳐 맞은 것도 나온다. 원문에 진짜 있는 것을 앞에 둔다.
        var groups: [[Int64]] = [[], [], []]
        for id in ids {
            guard let text = try readableText(id) else { continue }
            groups[query.closeness(in: text).rawValue].append(id)
        }
        return Array(groups.joined().prefix(limit))
    }

    // MARK: 3단계 — 오타

    /// 어디에도 없는 단어마다 색인에 있는 가장 비슷한 말을 찾는다.
    private func correct(_ query: Query, into corrections: inout [[Scalar]: [[Scalar]]]) throws {
        for word in query.words where word.count >= 3 && corrections[word] == nil {
            guard try match(Self.quoted(word), limit: 1).isEmpty else { continue }
            corrections[word] = try similarWords(to: word)
        }
    }

    /// 없는 단어를 비슷한 말로 바꿔, 모든 단어가 있는 이미지를 찾는다.
    private func findCorrected(_ query: Query, _ corrections: [[Scalar]: [[Scalar]]]) throws -> Findings {
        var expressions: [String] = [], words: [[Scalar]] = [], reading: [String] = []
        var changed = false
        for word in query.words {
            if let similar = corrections[word] {
                guard let best = similar.first else { return Findings() }
                changed = true
                expressions.append(Self.or(similar.map(Self.quoted)))
                words += similar
                reading.append(String(scalars: Hangul.compose(best)))
            } else {
                let expression = Self.expression(for: word)
                if !expression.isEmpty { expressions.append(expression) }
                words.append(word)
                reading.append(String(scalars: Hangul.compose(word)))
            }
        }
        guard changed else { return Findings() }
        let hits = try match(Self.and(expressions), limit: limit)
        return Findings(hits: hits.map { ($0, .corrected) }, reading: reading.joined(separator: " "), words: words)
    }

    private func similarWords(to word: [Scalar]) throws -> [[Scalar]] {
        let allowed = Typo.allowed(for: word.count)
        guard allowed > 0 else { return [] }
        let pieces = Set((0...(word.count - 3)).map { Array(word[$0..<($0 + 3)]) })
        let expression = Self.or(pieces.map(Self.quoted).sorted())
        var best = allowed
        var found: [[Scalar]: Int] = [:]
        for id in try match(expression, limit: candidates, order: .relevance) {
            guard let text = try readableText(id) else { continue }
            let keys = SearchText(text, spaces: .droppedNextToHangul).keys().scalars
            let near = Typo.closest(to: word, in: keys, allowing: best)
            guard let near else { continue }
            if near.distance < best { best = near.distance; found = [:] }
            for piece in near.pieces where piece.count >= 3 { found[piece, default: 0] += 1 }
        }
        return found.sorted { ($1.value, String(scalars: $0.key)) < ($0.value, String(scalars: $1.key)) }.prefix(5).map(\.key)
    }

    // MARK: 4단계 — 일부 단어

    /// 고친 단어도 함께 찾는다. "모니커 중고"에서 중고가 없어도 모니터는 보여준다.
    private func findSomeWords(_ query: Query, _ corrections: [[Scalar]: [[Scalar]]]) throws -> Findings {
        guard query.words.count > 1 else { return Findings() }
        let words = query.words.filter { $0.count >= 3 }.flatMap { corrections[$0] ?? [$0] }
        guard !words.isEmpty else { return Findings() }
        let hits = try match(Self.or(words.map(Self.quoted)), limit: limit)
        return Findings(hits: hits.map { ($0, .someWords) }, words: words)
    }

    // MARK: 색인

    private func match(_ expression: String, limit: Int, order: SortOrder? = nil) throws -> [Int64] {
        let sql = switch order ?? self.order {
        case .relevance: "SELECT rowid FROM words WHERE words MATCH ?1 ORDER BY rank LIMIT ?2"
        case .newest: "SELECT shot.id FROM words JOIN shot ON shot.id = words.rowid WHERE words MATCH ?1 ORDER BY shot.taken DESC LIMIT ?2"
        }
        return try database.rows(sql, [.text(expression), .integer(Int64(limit))]) { $0.integer(0) }
    }

    private func readableText(_ id: Int64) throws -> String? {
        try database.rows("SELECT text FROM shot WHERE id = ?1", [.integer(id)]) { $0.text(0) }.first ?? nil
    }

    // MARK: FTS5 표현식

    static func quoted(_ keys: [Scalar]) -> String {
        "\"" + String(scalars: keys).replacing("\"", with: "\"\"") + "\""
    }
    static func or(_ parts: [String]) -> String { parts.count == 1 ? parts[0] : parts.map { "(\($0))" }.joined(separator: " OR ") }
    static func and(_ parts: [String]) -> String { parts.count == 1 ? parts[0] : parts.map { "(\($0))" }.joined(separator: " AND ") }

    /// trigram 색인은 세 글자부터 찾는다. 글쇠가 두 개뿐이면 뒤에 올 수 있는 글자를 모두 붙여 찾는다.
    static func expression(for word: [Scalar]) -> String {
        switch word.count {
        case 3...: quoted(word)
        case 2: or(following.map { quoted(word + [$0]) })
        default: ""
        }
    }
    private static let following = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎㅏㅐㅑㅒㅓㅔㅕㅖㅗㅛㅜㅠㅡㅣ 0123456789abcdefghijklmnopqrstuvwxyz".unicodeScalars)
}

/// 다듬은 검색어.
struct Query {
    typealias Scalar = Unicode.Scalar

    /// 단어마다 누른 글쇠.
    let words: [[Scalar]]
    /// 검색어 전체를 이어 붙인 글쇠. "요금 표"로 "요금표"를 찾을 때 쓴다.
    let joined: [Scalar]
    private let readableWords: [SearchText]
    private let readableWhole: SearchText

    init(_ text: String) {
        readableWords = text.split(whereSeparator: \.isWhitespace).map { SearchText(String($0), spaces: .kept) }.filter { !$0.scalars.isEmpty }
        readableWhole = SearchText(text, spaces: .kept)
        words = readableWords.map { $0.joined().keys().scalars }
        joined = readableWhole.joined().keys().scalars
    }

    var isEmpty: Bool { joined.isEmpty }

    /// 모든 단어가 있거나, 이어 붙인 전체가 있는 것.
    var allWords: String? {
        var parts: [String] = []
        if joined.count >= 3 { parts.append(Finder.quoted(joined)) }
        let expressions = words.map(Finder.expression(for:)).filter { !$0.isEmpty }
        if words.count > 1, !expressions.isEmpty {
            parts.append(Finder.and(expressions))
        } else if joined.count < 3, let only = expressions.first {
            parts.append(only)
        }
        return parts.isEmpty ? nil : Finder.or(parts)
    }

    enum Closeness: Int {
        /// 띄어쓰기까지 그대로 있다.
        case exact = 0
        /// 띄어쓰기를 무시하면 있다.
        case ignoringSpaces = 1
        /// 덜 친 글자로만 맞는다.
        case halfTyped = 2
    }

    func closeness(in text: String) -> Closeness {
        let readable = SearchText(text, spaces: .kept)
        if readable.scalars.contains(part: readableWhole.scalars) || readableWords.allSatisfy({ readable.scalars.contains(part: $0.scalars) }) { return .exact }
        let joinedText = readable.joined().scalars
        if joinedText.contains(part: readableWhole.joined().scalars) || readableWords.allSatisfy({ joinedText.contains(part: $0.joined().scalars) }) { return .ignoringSpaces }
        return .halfTyped
    }
}

/// 글쇠를 몇 개 잘못 눌렀는지로 비슷한 말을 찾는다.
enum Typo {
    typealias Scalar = Unicode.Scalar

    /// 짧은 단어는 고치지 않는다. 글쇠 네 개에서 하나를 바꾸면 전혀 다른 단어가 되기 쉽다.
    static func allowed(for length: Int) -> Int { length < 5 ? 0 : length < 9 ? 1 : 2 }

    /// `text`에서 `word`와 가장 비슷한 부분들. 바꾸기, 빼기, 넣기, 이웃한 두 글쇠의 순서 바꾸기를 한 번으로 센다.
    static func closest(to word: [Scalar], in text: [Scalar], allowing limit: Int) -> (distance: Int, pieces: [[Scalar]])? {
        let length = word.count
        guard length > 0, !text.isEmpty else { return nil }
        let tooFar = limit + 1

        // 단어나 글자가 시작하는 곳에서만 맞추기 시작한다. 그러지 않으면 앞 글자의 받침을 끌고 들어온다.
        func canStart(at index: Int) -> Bool {
            guard index < text.count else { return false }
            let scalar = text[index]
            if Hangul.isConsonant(scalar) { return index + 1 < text.count && Hangul.isVowel(text[index + 1]) }
            if Hangul.isVowel(scalar) { return false }
            return scalar != " " && (index == 0 || text[index - 1] == " " || Hangul.isLetter(text[index - 1]))
        }

        // 세 줄만 들고 계산한다. 값과 함께 맞추기 시작한 위치도 옮긴다.
        var older = (cost: [Int](0...length), start: [Int](repeating: 0, count: length + 1))
        var previous = older
        var current = older
        var best = tooFar
        var ends: [Range<Int>] = []

        for column in text.indices {
            let opening = canStart(at: column) ? 0 : tooFar
            current.cost[0] = opening
            current.start[0] = column
            for row in 1...length {
                let same = word[row - 1] == text[column]
                var cost = (row == 1 ? opening : previous.cost[row - 1]) + (same ? 0 : 1)
                var start = row == 1 ? column : previous.start[row - 1]
                if previous.cost[row] + 1 < cost { cost = previous.cost[row] + 1; start = previous.start[row] }
                if current.cost[row - 1] + 1 < cost { cost = current.cost[row - 1] + 1; start = current.start[row - 1] }
                if row > 1, column > 0, word[row - 1] == text[column - 1], word[row - 2] == text[column], older.cost[row - 2] + 1 < cost {
                    cost = older.cost[row - 2] + 1
                    start = row == 2 ? column - 1 : older.start[row - 2]
                }
                current.cost[row] = cost
                current.start[row] = start
            }
            let cost = current.cost[length], start = current.start[length]
            if cost < best {
                best = cost
                ends = start <= column ? [start..<(column + 1)] : []
            } else if cost == best, best <= limit, ends.count < 8, start <= column {
                ends.append(start..<(column + 1))
            }
            (older, previous, current) = (previous, current, older)
        }
        guard best <= limit else { return nil }
        return (best, Array(Set(ends.map { Array(text[$0]) })))
    }
}
