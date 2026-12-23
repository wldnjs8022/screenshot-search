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
    /// 글자를 누른 글쇠. 두 번 누르지 않는 것은 뒤가 nil이다.
    private static let vowelKeys = vowels.map(keys(ofLetter:))
    private static let finalKeys = finals.map(keys(ofLetter:))
    private static func keys(ofLetter letter: Scalar) -> (Scalar, Scalar?) { parts[letter].map { ($0[0], $0[1]) } ?? (letter, nil) }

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
    @inline(__always) static func forEachKey(of scalar: Scalar, _ body: (Scalar) -> Void) {
        func press(_ keys: (Scalar, Scalar?)) {
            body(keys.0)
            if let second = keys.1 { body(second) }
        }
        if isSyllable(scalar) {
            let number = Int(scalar.value) - 0xAC00
            body(initials[number / 588])
            press(vowelKeys[number % 588 / 28])
            if number % 28 > 0 { press(finalKeys[number % 28 - 1]) }
        } else {
            press(isLetter(scalar) ? keys(ofLetter: scalar) : (scalar, nil))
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

    /// 한/영 자판을 잘못 두고 친 것으로 보고 되돌린 것. 그럴듯한 것부터 준다.
    ///
    ///     dhkdlvkdl → 와이파이      zoom ghldml → zoom 회의      ㅣㅑㅊ둔ㄷ → license
    static func otherReadings(of text: String) -> [String] {
        let words = text.precomposedStringWithCanonicalMapping.split(whereSeparator: \.isWhitespace)
        let hangul = words.map(asHangul), latin = words.map(asLatin)
        var readings: [String] = []
        // 모두 바꾼 것과, 짧은 단어는 영어로 둔 것. "db dusruf"는 "유 연결"보다 "db 연결"일 때가 많다.
        readings.append(zip(words, hangul).map { $1 ?? String($0) }.joined(separator: " "))
        readings.append(zip(words, hangul).map { word, hangul in word.unicodeScalars.count < 4 ? String(word) : hangul ?? String(word) }.joined(separator: " "))
        if latin.contains(where: { $0.hasLooseLetters }) {
            // "햣 ㅔㅕ노"의 햣처럼 우연히 온전한 글자가 된 단어까지 바꾼 것과, 낱자가 있는 단어만 바꾼 것.
            readings.append(latin.map(\.text).joined(separator: " "))
            readings.append(zip(words, latin).map { $1.hasLooseLetters ? $1.text : String($0) }.joined(separator: " "))
        }
        var seen: Set = [words.joined(separator: " ")]
        return readings.filter { seen.insert($0).inserted }
    }

    /// 단어 하나를 읽는 방법. 그럴듯한 것부터 준다. "햣"은 git이고 "야나"는 disk지만 한국어와 구별되지 않으므로, 색인에 있는지 보고 골라야 한다.
    static func readings(ofWord word: String) -> [String] {
        let latin = asLatin(Substring(word))
        return latin.hasLooseLetters ? [latin.text, word] : [word, asHangul(Substring(word)) ?? word, latin.text]
    }

    /// 온전한 글자로 모이지 않으면 원래 영어를 친 것으로 보고 nil을 준다. 마지막 글자는 치는 중일 수 있다(dyrmav → 요금ㅍ).
    private static func asHangul(_ word: Substring) -> String? {
        // 한글을 칠 때 Shift를 누르는 글쇠는 일곱 개뿐이다. "DB"처럼 다른 대문자가 있으면 영어다. 긴 것은 Caps Lock일 수 있다.
        if word.unicodeScalars.count < 4, word.unicodeScalars.contains(where: { $0.properties.isUppercase && hangulForLatin[$0] == nil }) { return nil }
        // 모두 대문자면 Caps Lock을 켜고 친 것이다. 그대로 읽으면 DYRMA가 "요금"이 아니라 "요끔"이 된다.
        let letters = word.unicodeScalars.filter(\.properties.isAlphabetic)
        let word = letters.count >= 4 && letters.allSatisfy(\.properties.isUppercase) ? Substring(word.lowercased()) : word
        let keys = word.unicodeScalars.map { hangulForLatin[$0] ?? hangulForLatin[$0.properties.lowercaseMapping.unicodeScalars.first!] ?? $0 }
        let composed = compose(keys)
        guard composed.contains(where: isSyllable), !composed.dropLast().contains(where: isLetter), !isVowel(composed.last!) else { return nil }
        let result = String(scalars: composed)
        return result == word ? nil : result
    }

    private static func asLatin(_ word: Substring) -> (text: String, hasLooseLetters: Bool) {
        let scalars = Array(word.unicodeScalars)
        return (String(scalars: keys(of: scalars).map { latinForHangul[$0] ?? $0 }).lowercased(), scalars.contains(where: isLetter))
    }
}

extension String {
    init(scalars: some Sequence<Unicode.Scalar>) {
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars)
        self.init(view)
    }
}
