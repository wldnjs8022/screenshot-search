import Foundation

/// 검색하기 좋게 다듬은 글자. 글자마다 원문의 어디에서 왔는지 기억해서, 맞은 곳을 원문에 표시할 수 있다.
///
/// 원문은 NFC로 정리된 문자열이라고 본다. `origin`은 그 문자열의 유니코드 스칼라 위치다.
struct SearchText {
    typealias Scalar = Unicode.Scalar

    var scalars: [Scalar] = []
    var origin: [Int32] = []

    enum Spaces {
        /// 단어 사이의 빈칸을 하나씩 남긴다.
        case kept
        /// 한글에 붙은 빈칸을 없앤다. "요금 표"와 "요금표"가 같아지고, 줄이 바뀌며 갈라진 단어도 이어진다.
        /// 영어 단어 사이의 빈칸은 남는다.
        case droppedNextToHangul
    }

    init() {}

    /// 글자와 숫자만 남긴다. 영어는 소문자로, 전각 문자는 보통 문자로 바꾸고, 3,000은 3000으로 만든다.
    init(_ text: String, spaces: Spaces) {
        let folded = Self.fold(text)
        scalars.reserveCapacity(folded.scalars.count)
        origin.reserveCapacity(folded.scalars.count)
        var gap = false
        for (index, scalar) in folded.scalars.enumerated() {
            if Self.isWordScalar(scalar) {
                if gap, let last = scalars.last {
                    let joins = spaces == .droppedNextToHangul && (Hangul.isHangul(last) || Hangul.isHangul(scalar))
                    if !joins { append(" ", from: folded.origin[index]) }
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

    /// 한글을 글쇠 단위로 푼 것. 색인과 검색어 비교는 모두 이 모양으로 한다.
    func keys() -> SearchText {
        var result = SearchText()
        result.scalars.reserveCapacity(scalars.count * 3)
        result.origin.reserveCapacity(scalars.count * 3)
        for (index, scalar) in scalars.enumerated() {
            Hangul.forEachKey(of: scalar) { result.append($0, from: origin[index]) }
        }
        return result
    }

    /// 한글에 붙은 빈칸을 뺀 것.
    func joined() -> SearchText {
        var result = SearchText()
        for (index, scalar) in scalars.enumerated() {
            if scalar == " " {
                let before = index > 0 && Hangul.isHangul(scalars[index - 1])
                let after = index + 1 < scalars.count && Hangul.isHangul(scalars[index + 1])
                if before || after { continue }
            }
            result.append(scalar, from: origin[index])
        }
        return result
    }

    private mutating func append(_ scalar: Scalar, from position: Int32) {
        scalars.append(scalar)
        origin.append(position)
    }

    private static func fold(_ text: String) -> SearchText {
        var result = SearchText()
        for (index, scalar) in text.precomposedStringWithCanonicalMapping.unicodeScalars.enumerated() {
            let position = Int32(index)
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

    private static func isDigit(_ scalars: [Scalar], at index: Int) -> Bool {
        scalars.indices.contains(index) && (0x30...0x39).contains(scalars[index].value)
    }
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
