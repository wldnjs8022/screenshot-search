import Foundation

/// 한글을 두벌식 자판의 글쇠 단위로 다룬다.
///
/// "요금"을 ㅇㅛㄱㅡㅁ으로 풀어 두면 덜 친 "요그"도 앞부분이 그대로 맞고,
/// 글쇠 하나를 잘못 누른 오타도 한 글자 차이로 비교할 수 있다.
enum Hangul {
    typealias Scalar = Unicode.Scalar

    // 한 줄에 하나씩 선언한다. Swift 6.4는 let 하나에 클로저를 여러 개 쓰면 모두 첫 번째 것으로 컴파일한다.
    static let initials = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ".unicodeScalars)
    static let vowels = Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ".unicodeScalars)
    static let finals = Array("ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ".unicodeScalars)

    /// 글쇠를 두 번 눌러 만드는 글자. ㅘ는 ㅗㅏ, ㅄ은 ㅂㅅ.
    static let parts: [Scalar: [Scalar]] = {
        let table = [
            "ㅘ": "ㅗㅏ", "ㅙ": "ㅗㅐ", "ㅚ": "ㅗㅣ", "ㅝ": "ㅜㅓ", "ㅞ": "ㅜㅔ", "ㅟ": "ㅜㅣ", "ㅢ": "ㅡㅣ",
            "ㄳ": "ㄱㅅ", "ㄵ": "ㄴㅈ", "ㄶ": "ㄴㅎ", "ㄺ": "ㄹㄱ", "ㄻ": "ㄹㅁ", "ㄼ": "ㄹㅂ", "ㄽ": "ㄹㅅ",
            "ㄾ": "ㄹㅌ", "ㄿ": "ㄹㅍ", "ㅀ": "ㄹㅎ", "ㅄ": "ㅂㅅ",
        ]
        var result: [Scalar: [Scalar]] = [:]
        for (whole, pair) in table { result[whole.unicodeScalars.first!] = Array(pair.unicodeScalars) }
        return result
    }()
    static let whole: [[Scalar]: Scalar] = {
        var result: [[Scalar]: Scalar] = [:]
        for (scalar, pair) in parts { result[pair] = scalar }
        return result
    }()

    private static let initialIndex = index(of: initials)
    private static let vowelIndex = index(of: vowels)
    private static let finalIndex = index(of: finals)
    private static let initialKeys = initials.map { [$0] }
    private static let vowelKeys = vowels.map { parts[$0] ?? [$0] }
    private static let finalKeys = finals.map { parts[$0] ?? [$0] }

    private static func index(of letters: [Scalar]) -> [Scalar: Int] {
        var result: [Scalar: Int] = [:]
        for (position, letter) in letters.enumerated() { result[letter] = position }
        return result
    }

    // MARK: 구분

    @inline(__always) static func isSyllable(_ scalar: Scalar) -> Bool { (0xAC00...0xD7A3).contains(scalar.value) }
    /// 낱자 하나. ㄱ, ㅏ, ㄳ 같은 호환용 자모.
    @inline(__always) static func isLetter(_ scalar: Scalar) -> Bool { (0x3131...0x3163).contains(scalar.value) }
    @inline(__always) static func isHangul(_ scalar: Scalar) -> Bool { isSyllable(scalar) || isLetter(scalar) }
    @inline(__always) static func isConsonant(_ scalar: Scalar) -> Bool { (0x3131...0x314E).contains(scalar.value) }
    @inline(__always) static func isVowel(_ scalar: Scalar) -> Bool { (0x314F...0x3163).contains(scalar.value) }

    // MARK: 풀기와 모으기

    /// 글자 하나를 누른 글쇠로 푼다. 확은 ㅎㅗㅏㄱ, 값은 ㄱㅏㅂㅅ. 한글이 아니면 그대로 둔다.
    static func forEachKey(of scalar: Scalar, _ body: (Scalar) -> Void) {
        if isSyllable(scalar) {
            let number = Int(scalar.value) - 0xAC00
            initialKeys[number / 588].forEach(body)
            vowelKeys[number % 588 / 28].forEach(body)
            let final = number % 28
            if final > 0 { finalKeys[final - 1].forEach(body) }
        } else if isLetter(scalar), let pair = parts[scalar] {
            pair.forEach(body)
        } else {
            body(scalar)
        }
    }

    static func keys(of scalars: [Scalar]) -> [Scalar] {
        var result: [Scalar] = []
        result.reserveCapacity(scalars.count * 3)
        for scalar in scalars { forEachKey(of: scalar) { result.append($0) } }
        return result
    }

    /// 글쇠를 차례로 눌렀을 때 화면에 보이는 글자.
    static func compose(_ keys: [Scalar]) -> [Scalar] {
        var output: [Scalar] = []
        var initial: Scalar?
        var vowel: Scalar?
        var final: Scalar?

        func finish() {
            if let consonant = initial, let vowel {
                let last = final.map { finalIndex[$0]! + 1 } ?? 0
                output.append(Scalar(UInt32(0xAC00 + initialIndex[consonant]! * 588 + vowelIndex[vowel]! * 28 + last))!)
            } else if let single = initial ?? vowel {
                output.append(single)
            }
            initial = nil; vowel = nil; final = nil
        }

        for key in keys.flatMap({ parts[$0] ?? [$0] }) {
            if isVowel(key) {
                if let held = final {
                    // 받침이 다음 글자의 첫소리로 넘어간다: 간 + ㅏ → 가나
                    let moved: Scalar
                    if let pair = parts[held] { final = pair[0]; moved = pair[1] } else { final = nil; moved = held }
                    finish()
                    initial = moved; vowel = key
                } else if let held = vowel {
                    if let joined = whole[[held, key]] { vowel = joined } else { finish(); vowel = key }
                } else {
                    vowel = key
                }
            } else if isConsonant(key) {
                if initial != nil, vowel != nil, final == nil, finalIndex[key] != nil {
                    final = key
                } else if let held = final, let joined = whole[[held, key]] {
                    final = joined
                } else {
                    finish(); initial = key
                }
            } else {
                finish(); output.append(key)
            }
        }
        finish()
        return output
    }

    // MARK: 한/영 자판

    private static let keyboard: [(latin: Scalar, hangul: Scalar)] = Array(zip(
        "rRseEfaqQtTdwWczxvgkoiOjpuPhynbml".unicodeScalars,
        "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎㅏㅐㅑㅒㅓㅔㅕㅖㅗㅛㅜㅠㅡㅣ".unicodeScalars)).map { (latin: $0.0, hangul: $0.1) }
    private static let hangulForLatin: [Scalar: Scalar] = {
        var result: [Scalar: Scalar] = [:]
        for key in keyboard { result[key.latin] = key.hangul }
        return result
    }()
    private static let latinForHangul: [Scalar: Scalar] = {
        var result: [Scalar: Scalar] = [:]
        for key in keyboard { result[key.hangul] = key.latin }
        return result
    }()

    /// 영문 자판으로 친 한글을 되돌린다: dhkdlvkdl → 와이파이.
    /// 온전한 글자로만 모이지 않으면 원래 영어를 친 것으로 보고 nil을 준다.
    static func readAsHangul(_ text: String) -> String? {
        var keys: [Scalar] = []
        for scalar in text.unicodeScalars {
            if scalar == " " { keys.append(scalar); continue }
            let lower = scalar.properties.lowercaseMapping.unicodeScalars.first!
            guard let key = hangulForLatin[scalar] ?? hangulForLatin[lower] else { return nil }
            keys.append(key)
        }
        let composed = compose(keys)
        guard composed.contains(where: isSyllable), !composed.contains(where: isLetter) else { return nil }
        return String(scalars: composed)
    }

    /// 한글 자판으로 친 영어를 되돌린다: ㅣㅑㅊ둔ㄷ → license.
    /// 낱자가 섞여 있을 때만 한다. 온전한 글자뿐이면 한글을 친 것이다.
    static func readAsLatin(_ text: String) -> String? {
        let scalars = Array(text.precomposedStringWithCanonicalMapping.unicodeScalars)
        guard scalars.contains(where: isLetter) else { return nil }
        let latin = keys(of: scalars).map { latinForHangul[$0] ?? $0 }
        guard !latin.contains(where: isHangul) else { return nil }
        return String(scalars: latin).lowercased()
    }
}

extension String {
    init(scalars: some Sequence<Unicode.Scalar>) {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        self.init(view)
    }
}
