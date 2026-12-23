import Foundation

/// 검색하기 좋게 다듬은 글자. 글자마다 원문의 어디에서 왔는지 기억해서, 맞은 곳을 원문에 표시할 수 있다.
///
/// `origin`은 원문을 NFC로 정리한 문자열의 유니코드 스칼라 위치다.
struct SearchText {
    typealias Scalar = Unicode.Scalar

    var scalars: [Scalar] = []
    var origin: [Int32] = []

    init() {}

    /// 글자와 숫자만 남긴다. 영어는 소문자로, 전각 문자는 보통 문자로 바꾸고, 3,000은 3000으로 만든다.
    ///
    /// 한글에 붙은 빈칸은 없앤다. "요금 표"와 "요금표"가 같아지고, 줄이 바뀌며 갈라진 단어도 이어진다.
    /// 영어 단어 사이의 빈칸은 남긴다. 다만 Wi-Fi와 wifi, GPT-4와 gpt4, 16 GB와 16gb는 같은 말로 본다.
    init(_ text: String) { self.init(folded: Self.fold(text.precomposedStringWithCanonicalMapping)) }

    private init(folded: SearchText) {
        reserveCapacity(folded.scalars.count)
        var gap = false
        for index in folded.scalars.indices {
            let scalar = folded.scalars[index]
            if Self.isWordScalar(scalar) {
                if gap, let last = scalars.last, !Hangul.isHangul(last), !Hangul.isHangul(scalar) {
                    let isNumber = Self.isDigit(scalar), isHyphenated = index > 1 && Self.isHyphen(folded.scalars[index - 1]) && Self.isWordScalar(folded.scalars[index - 2])
                    if isNumber == Self.isDigit(last), isNumber || !isHyphenated {
                        // 빈칸의 위치를 다음 글자의 위치로 적으면 둘이 한 글자에서 나온 것처럼 보인다. 실제로 떨어진 곳을 적는다.
                        // ½은 한 글자가 "1 2"로 풀린다. 그 자리를 넘으면 글의 끝을 벗어날 수 있다.
                        append(" ", from: min(origin[origin.count - 1] + 1, folded.origin[index]))
                    }
                }
                gap = false
                append(scalar, from: folded.origin[index])
            } else if scalar == ",", Self.isDigit(folded.scalars, at: index - 1), Self.isDigit(folded.scalars, at: index + 1) {
                continue
            } else {
                gap = true
            }
        }
    }

    /// 이미지에서 읽어 저장해 둔 글. 저장할 때 NFC로 정리했으므로 다시 하지 않는다. 치는 동안 글쇠마다 수천 개를 비교하기 때문이다.
    /// 전화번호와 계좌번호는 이음표 없이 쳐도 찾도록, 붙여 쓴 것을 뒤에 덧붙인다.
    /// 검색어에는 빈칸 두 개가 이어지지 않으므로, 덧붙인 것에 걸쳐서 맞는 일은 없다.
    init(document text: String) {
        let folded = Self.fold(text), letters = folded.scalars
        self.init(folded: folded)
        var start = 0
        while start < letters.count {
            guard Self.isDigit(letters[start]) else { start += 1; continue }
            var end = start + 1, digits = 1
            while Self.isDigit(letters, at: end) || end < letters.count && (Self.isHyphen(letters[end]) || letters[end] == ".") && Self.isDigit(letters, at: end + 1) {
                if Self.isDigit(letters[end]) { digits += 1 }
                end += 1
            }
            if digits >= Self.shortestNumber, digits < end - start {
                append(" ", from: (origin.last ?? 0) + 1)
                append(" ", from: folded.origin[start] - 1)
                for place in start..<end where Self.isDigit(letters[place]) { append(letters[place], from: folded.origin[place]) }
            }
            start = end
        }
    }

    /// 검색어의 긴 번호를 붙여 쓴 것. 010-1234-5678은 01012345678이 된다. 바뀌는 것이 없으면 nil.
    static func joiningNumbers(in query: String) -> String? {
        let joined = query.replacing(/[0-9]+(?:[-.][0-9]+)+/) { match in
            let digits = match.output.filter(\.isNumber)
            return digits.count >= shortestNumber ? digits : String(match.output)
        }
        return joined == query ? nil : joined
    }
    /// "3-5"나 "10-20"까지 붙이면 35를 찾을 때 나온다.
    private static let shortestNumber = 7

    /// 한글을 글쇠 단위로 푼 것. 색인과 검색어 비교는 모두 이 모양으로 한다.
    func keys() -> SearchText {
        var result = SearchText()
        result.reserveCapacity(scalars.count * 3)
        for index in scalars.indices { Hangul.forEachKey(of: scalars[index]) { result.append($0, from: origin[index]) } }
        return result
    }

    /// 글쇠로 푼 글에 `word`가 글자 중간에서 잘리지 않고 들어 있는지. "통제 중부"에 "제주"는 없다.
    func containsWholeLetters(of word: [Scalar]) -> Bool {
        var start = 0
        while let range = scalars.firstRange(of: word, from: start) {
            let opens = range.lowerBound == 0 || origin[range.lowerBound] != origin[range.lowerBound - 1]
            let ends = range.upperBound == scalars.count || origin[range.upperBound] != origin[range.upperBound - 1]
            if opens, ends { return true }
            start = range.lowerBound + 1
        }
        return false
    }

    /// 글쇠 범위를 글자 단위로 넓힌다. ㅈㅜㅇㄱ은 "중국"의 ㅈㅜㅇㄱㅜㄱ이 된다.
    func wholeLetters(around range: Range<Int>) -> Range<Int> {
        var (start, end) = (range.lowerBound, range.upperBound)
        while start > 0, origin[start - 1] == origin[start] { start -= 1 }
        while end < scalars.count, origin[end] == origin[end - 1] { end += 1 }
        return start..<end
    }

    /// 원문에서 바로 앞이 빈칸이나 기호인지.
    func startsWord(at index: Int) -> Bool { index == 0 || scalars[index - 1] == " " || origin[index] - origin[index - 1] > 1 }

    /// "있는 문서"의 "는문"처럼, 단어 중간에서 시작해 다음 단어로 넘어가는지.
    func straddlesWords(_ range: Range<Int>) -> Bool {
        !startsWord(at: range.lowerBound) && range.dropFirst().contains(where: startsWord)
    }

    @inline(__always) private mutating func append(_ scalar: Scalar, from position: Int32) {
        scalars.append(scalar)
        origin.append(position)
    }

    private mutating func reserveCapacity(_ count: Int) {
        scalars.reserveCapacity(count)
        origin.reserveCapacity(count)
    }

    private static func fold(_ text: String) -> SearchText {
        var result = SearchText()
        result.reserveCapacity(text.utf8.count)
        var position: Int32 = -1
        for scalar in text.unicodeScalars {
            position += 1
            switch scalar.value {
            case 0x41...0x5A:
                result.append(Scalar(scalar.value + 32)!, from: position)
            case 0..<0x80:
                result.append(scalar, from: position)
            default:
                if Hangul.isHangul(scalar) {
                    result.append(scalar, from: position)
                } else if scalar == "·" || scalar == "•" || scalar == "…" {
                    result.append(" ", from: position)
                } else {
                    for folded in String(scalar).precomposedStringWithCompatibilityMapping.lowercased().unicodeScalars {
                        result.append(folded, from: position)
                    }
                }
            }
        }
        return result
    }

    static func isWordScalar(_ scalar: Scalar) -> Bool {
        switch scalar.value {
        case 0x30...0x39, 0x41...0x5A, 0x61...0x7A: true
        case 0..<0x80: false
        default: Hangul.isHangul(scalar) || scalar.properties.isAlphabetic || scalar.properties.numericType != nil
        }
    }

    private static func isDigit(_ scalar: Scalar) -> Bool { (0x30...0x39).contains(scalar.value) }
    private static func isDigit(_ scalars: [Scalar], at index: Int) -> Bool { scalars.indices.contains(index) && isDigit(scalars[index]) }
    private static func isHyphen(_ scalar: Scalar) -> Bool { scalar == "-" || scalar == "\u{2010}" }
}

extension Array where Element == Unicode.Scalar {
    /// 이 배열 안에서 `part`가 처음 나오는 곳.
    func firstRange(of part: [Unicode.Scalar], from start: Int = 0) -> Range<Int>? {
        guard !part.isEmpty, part.count <= count - start else { return nil }
        return withUnsafeBufferPointer { text in
            part.withUnsafeBufferPointer { part in
                let first = part[0]
                var index = start
                while index <= text.count - part.count {
                    if text[index] == first {
                        var length = 1
                        while length < part.count, text[index + length] == part[length] { length += 1 }
                        if length == part.count { return index..<(index + length) }
                    }
                    index += 1
                }
                return nil
            }
        }
    }

    func contains(part: [Unicode.Scalar]) -> Bool { firstRange(of: part) != nil }
}
