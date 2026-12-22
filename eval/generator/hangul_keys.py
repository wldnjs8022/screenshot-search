"""Two-set (dubeolsik) Korean keyboard: text to key presses and back.

Used to prove that half-typed queries and wrong-input-source queries are what a person would really see.
Standard two-set rules written from memory; not compared with the macOS input method itself.
"""
CHO = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
JUNG = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
JONG = " ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
KEY = dict(zip("rRseEfaqQtTdwWczxvgkoiOjpuPhynbml", "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎㅏㅐㅑㅒㅓㅔㅕㅖㅗㅛㅜㅠㅡㅣ"))
JAMO = {v: k for k, v in KEY.items()}
PAIR = {"ㅗㅏ": "ㅘ", "ㅗㅐ": "ㅙ", "ㅗㅣ": "ㅚ", "ㅜㅓ": "ㅝ", "ㅜㅔ": "ㅞ", "ㅜㅣ": "ㅟ", "ㅡㅣ": "ㅢ",
        "ㄱㅅ": "ㄳ", "ㄴㅈ": "ㄵ", "ㄴㅎ": "ㄶ", "ㄹㄱ": "ㄺ", "ㄹㅁ": "ㄻ", "ㄹㅂ": "ㄼ", "ㄹㅅ": "ㄽ", "ㄹㅌ": "ㄾ",
        "ㄹㅍ": "ㄿ", "ㄹㅎ": "ㅀ", "ㅂㅅ": "ㅄ"}
SPLIT = {v: k for k, v in PAIR.items()}

def keys(text):
    out = []
    for ch in text:
        n = ord(ch) - 0xAC00
        parts = [CHO[n // 588], JUNG[n % 588 // 28], JONG[n % 28].strip()] if 0 <= n < 11172 else [ch]
        for p in parts:
            for j in SPLIT.get(p, p): out.append(JAMO.get(j, j))
    return "".join(out)

def compose(pressed):
    out, c, v, t = [], "", "", ""
    def syl(c, v, t): return chr(0xAC00 + CHO.index(c) * 588 + JUNG.index(v) * 28 + JONG.index(t or " ")) if c and v else c or v
    for k in pressed:
        j = KEY.get(k) or KEY.get(k.lower())
        if not j:
            if c or v: out.append(syl(c, v, t))
            out.append(k); c = v = t = ""
        elif j in JUNG:
            if t:                                   # the last consonant moves on to the new syllable
                left, move = (SPLIT[t][0], SPLIT[t][1]) if t in SPLIT else ("", t)
                out.append(syl(c, v, left)); c, v, t = move, j, ""
            elif v and v + j in PAIR: v = PAIR[v + j]
            elif v: out.append(syl(c, v, "")); c, v = "", j
            else: v = j
        else:
            if c and v and not t and j in JONG: t = j
            elif t and t + j in PAIR: t = PAIR[t + j]
            else:
                if c or v: out.append(syl(c, v, t))
                c, v, t = j, "", ""
    if c or v: out.append(syl(c, v, t))
    return "".join(out)

if __name__ == "__main__":
    for w in ["요금표", "반품 접수", "무선 청소기", "가계부", "영수증", "제주 여행", "위내시경", "값이 닭과 괜찮다", "전세 계약", "와이파이"]:
        k = keys(w); assert compose(k) == w, (w, k, compose(k))
        print(w, k, " > ".join(compose(k[:i]) for i in range(max(1, len(k) - 5), len(k) + 1)))
    print("license ->", compose("license"))
