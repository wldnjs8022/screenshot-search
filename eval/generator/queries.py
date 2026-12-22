#!/usr/bin/env python3
"""Writes ../queries.jsonl and validates it against ../docs.jsonl.

Queries were written from what was drawn, before any OCR was run, and every query was then
judged against the full text and picture of all images.
relevant   = someone who typed this could be looking for this image and would accept it.
borderline = the word or topic is only touched in passing. Leave these out of the ranking, or report both ways.
target     = the image the query was written for; null when it asks for a whole kind of image.
Keys are resolved to image ids through Order.swift, so image numbers are never typed by hand.
"""
import json, os, re, sys, unicodedata
from collections import Counter
from hangul_keys import keys, compose

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
KEYS = re.findall(r'^\s+"(\w+)",', open(os.path.join(HERE, "Order.swift"), encoding="utf-8").read(), re.M)
ID = {k: f"img-{i + 1:03d}" for i, k in enumerate(KEYS)}

PRICES = "price_cloud price_notes price_design price_hosting price_gym"
RECEIPTS = "rcpt_cafe rcpt_mart rcpt_en rcpt_app"

# type, text, target ("" = a whole kind of image), relevant, borderline, extra
Q = [
    # ---- exact: every word of the query stands in the image as it is
    ("exact", "강제 추출", "err_disk", "err_disk", "", {}),
    ("exact", "사본으로 저장", "err_save", "err_save", "", {}),
    ("exact", "PG-4102", "err_payment", "err_payment", "", {}),
    ("exact", "순환 대기", "slide_os", "slide_os", "", {}),
    ("exact", "운송장 번호", "parcel_ko", "parcel_ko email_inbox parcel_en", "", {}),
    ("exact", "connection pool", "chat_work", "chat_work", "", {}),
    ("exact", "No space left on device", "term_disk", "term_disk", "", {}),
    ("exact", "공복 혈당", "health_result", "health_result", "", {}),
    ("exact", "포트 포워딩", "set_router", "set_router", "", {}),
    ("exact", "모퉁이커피", "rcpt_cafe", "rcpt_cafe bank_card email_inbox", "", {}),
    ("exact", "월세", "bank_rent", "bank_rent sheet_budget cal_month", "", {}),
    ("exact", "stale-while-revalidate", "art_cache", "art_cache", "", {}),
    ("exact", "기말고사 시간표", "cal_exam", "cal_exam", "", {}),
    ("exact", "솔방울랩", "job_ad", "job_ad email_inbox chat_work", "desktop_full", {}),
    ("exact", "License key", "rcpt_app", "rcpt_app", "", {}),
    ("exact", "고기국수", "note_trip", "note_trip", "", {}),
    ("exact", "시청역 3번 출구", "chat_market", "chat_market", "", {}),
    ("exact", "바다에 가지 않았다", "video_sub", "video_sub", "", {}),

    # ---- partial: inside a compound, spaced differently, or without its particle or ending
    ("partial", "요금 표", "price_cloud", PRICES, "", {"how": "spacing"}),
    ("partial", "구름창고 요금", "price_cloud", "price_cloud email_inbox", "", {"how": "inside compound"}),
    ("partial", "가상서버 요금", "price_hosting", "price_hosting", "", {"how": "spacing"}),
    ("partial", "확정 일자", "art_lease", "art_lease", "", {"how": "spacing"}),
    ("partial", "체감온도", "weather", "weather", "", {"how": "spacing"}),
    ("partial", "검진 결과", "health_result", "health_result", "", {"how": "inside compound"}),
    ("partial", "청소기", "prod_vacuum", "prod_vacuum", "", {"how": "inside compound"}),
    ("partial", "화상면접", "cal_month", "cal_month email_inbox", "note_trip", {"how": "spacing"}),
    ("partial", "무료 취소", "hotel_ko", "hotel_ko hotel_en", "", {"how": "without particle"}),
    ("partial", "재고현황", "sheet_stock", "sheet_stock", "", {"how": "spacing"}),
    ("partial", "합계 음수", "term_git", "term_git", "", {"how": "without particle"}),
    ("partial", "중복 주문", "code_python", "code_python", "", {"how": "without particle"}),
    ("partial", "전기주전자", "prod_kettle", "prod_kettle", "", {"how": "spacing"}),
    ("partial", "상평통보", "slide_history", "slide_history", "", {"how": "without particle"}),
    ("partial", "내시경", "clinic", "clinic cal_month", "", {"how": "inside compound"}),
    ("partial", "신규 입사", "desktop_full", "desktop_full", "", {"how": "inside compound"}),
    ("partial", "썸네일", "code_swift", "code_swift", "", {"how": "without particle"}),
    ("partial", "종량제 봉투", "rcpt_mart", "rcpt_mart", "", {"how": "spacing"}),

    # ---- paraphrase: no content word in common with any relevant image ("content" lists the stems that are checked)
    ("paraphrase", "송금 내역", "bank_send", "bank_send bank_rent", "", {"content": "송금 내역"}),
    ("paraphrase", "잠 안 올 때", "art_sleep", "art_sleep", "", {"content": "잠"}),
    ("paraphrase", "부동산 사기 예방", "art_lease", "art_lease", "", {"content": "부동산 사기 예방"}),
    ("paraphrase", "홍수 피해", "art_rain", "art_rain", "", {"content": "홍수 피해"}),
    ("paraphrase", "병원 예약", "clinic", "clinic", "cal_month cal_week", {"content": "병원 예약"}),
    ("paraphrase", "친구들이랑 저녁 약속", "chat_dinner", "chat_dinner", "cal_month", {"content": "친구 저녁 약속"}),
    ("paraphrase", "물건값 흥정", "chat_market", "chat_market", "", {"content": "물건 값 흥정"}),
    ("paraphrase", "휴면 계정 조회", "code_sql", "code_sql", "", {"content": "휴면 계정 조회"}),
    ("paraphrase", "사이즈 안 맞는 옷", "parcel_return", "parcel_return", "", {"content": "사이즈 맞 옷"}),
    ("paraphrase", "당뇨 위험", "health_result", "health_result", "", {"content": "당뇨 위험"}),
    ("paraphrase", "아침밥 주는 숙소", "hotel_ko", "hotel_ko", "", {"content": "아침 밥 숙소"}),
    ("paraphrase", "사이트 느려졌을 때 대화", "chat_work", "chat_work", "", {"content": "사이트 느려 대화"}),
    ("paraphrase", "컴퓨터 용량 부족", "set_storage", "set_storage term_disk", "", {"content": "컴퓨터 용량 부족"}),
    ("paraphrase", "엔화 시세", "bank_fx", "bank_fx", "", {"content": "엔화 시세"}),
    ("paraphrase", "헬스장 PT 비용", "price_gym", "price_gym", "", {"content": "헬스 PT 비용"}),
    ("paraphrase", "외장하드 안 빠짐", "err_disk", "err_disk", "", {"content": "외장 하드 빠"}),
    ("paraphrase", "디자인 프로그램 가격", "price_design", "price_design", "", {"content": "디자인 프로그램 가격"}),
    ("paraphrase", "부모님이 보내준 반찬", "chat_mom", "chat_mom", "", {"content": "부모 보내 반찬"}),

    # ---- crosslingual: Korean for an English-only image, and the reverse
    ("crosslingual", "싱크대 물 새는 거", "chat_landlord", "chat_landlord", "", {"direction": "ko-en"}),
    ("crosslingual", "광합성", "slide_bio", "slide_bio", "", {"direction": "ko-en"}),
    ("crosslingual", "레몬 파스타", "recipe_pasta", "recipe_pasta", "", {"direction": "ko-en"}),
    ("crosslingual", "등산 가방", "prod_backpack", "prod_backpack", "", {"direction": "ko-en"}),
    ("crosslingual", "경사하강법", "slide_ml", "slide_ml", "", {"direction": "ko-en"}),
    ("crosslingual", "재시도 코드", "code_ts", "code_ts", "term_server", {"direction": "ko-en"}),
    ("crosslingual", "리스본 탑승권", "flight_en", "flight_en", "", {"direction": "ko-en"}),
    ("crosslingual", "지역별 매출", "sheet_sales", "sheet_sales", "", {"direction": "ko-en"}),
    ("crosslingual", "방해 금지 시간", "set_notify", "set_notify", "", {"direction": "ko-en"}),
    ("crosslingual", "노트 앱 구독료", "price_notes", "price_notes", "", {"direction": "ko-en"}),
    ("crosslingual", "프로그램 튕김", "err_crash", "err_crash", "", {"direction": "ko-en"}),
    ("crosslingual", "연어 먹은 식당", "rcpt_en", "rcpt_en", "", {"direction": "ko-en"}),
    ("crosslingual", "carrot cake", "recipe_cake", "recipe_cake", "", {"direction": "en-ko"}),
    ("crosslingual", "supply and demand", "slide_econ", "slide_econ", "", {"direction": "en-ko"}),
    ("crosslingual", "office chair", "prod_chair", "prod_chair", "", {"direction": "en-ko"}),
    ("crosslingual", "keyboard shortcuts", "set_keys", "set_keys", "", {"direction": "en-ko"}),
    ("crosslingual", "screen resolution", "set_display", "set_display", "", {"direction": "en-ko"}),
    ("crosslingual", "flight to Fukuoka", "flight_ko", "flight_ko", "", {"direction": "en-ko"}),

    # ---- descriptive: the kind of thing it is, a word that is not in any relevant image
    ("descriptive", "영수증", "", RECEIPTS, "", {}),
    ("descriptive", "에러 창", "", "err_disk err_save err_crash err_payment", "", {}),
    ("descriptive", "비행기 표", "", "flight_ko flight_en", "", {}),
    ("descriptive", "기차표", "train_ko", "train_ko", "cal_month", {}),
    ("descriptive", "채팅 캡처", "", "chat_dinner chat_work chat_landlord chat_mom chat_market", "clinic", {}),
    ("descriptive", "레시피", "", "recipe_kimchi recipe_pasta recipe_cake", "", {}),
    ("descriptive", "강의 자료", "", "slide_os slide_bio slide_econ slide_ml slide_history", "", {}),
    ("descriptive", "채용 공고", "job_ad", "job_ad", "", {}),
    ("descriptive", "소스 코드", "", "code_swift code_python code_sql code_ts code_diff", "term_build", {}),
    ("descriptive", "터미널", "", "term_build term_git term_server term_disk", "desktop_full", {}),
    ("descriptive", "뉴스 기사", "art_rain", "art_rain art_coral", "art_sleep art_lease", {}),
    ("descriptive", "환경설정", "", "set_display set_notify set_keys set_router set_storage", "", {}),
    ("descriptive", "논문", "art_paper", "art_paper", "", {}),
    ("descriptive", "엑셀", "", "sheet_budget sheet_sales sheet_stock", "", {}),
    ("descriptive", "달력", "", "cal_month cal_week", "", {}),
    ("descriptive", "쇼핑몰 상품 페이지", "", "prod_vacuum prod_chair prod_backpack prod_kettle", "", {}),
    ("descriptive", "메일함", "email_inbox", "email_inbox", "", {}),
    ("descriptive", "전시회 티켓", "qr_ticket", "qr_ticket", "", {}),

    # ---- visual: what it looks like
    ("visual", "파란 막대그래프", "chart_bar", "chart_bar", "", {}),
    ("visual", "지도", "map_park", "map_park", "map_transit hotel_en", {}),
    ("visual", "노을 지는 산", "illus_mountain", "illus_mountain", "", {}),
    ("visual", "고양이 그림", "illus_cat", "illus_cat", "", {}),
    ("visual", "보라색 주황색 점 그래프", "chart_scatter", "chart_scatter", "", {}),
    ("visual", "주식 차트", "chart_candle", "chart_candle", "", {}),
    ("visual", "도넛 그래프", "chart_pie", "chart_pie", "", {}),
    ("visual", "빨간 꺾은선 그래프", "chart_line", "chart_line", "", {}),
    ("visual", "노란 포스트잇", "wifi_note", "wifi_note", "desktop_full", {}),
    ("visual", "QR코드", "", "qr_ticket train_ko flight_en", "", {}),
    ("visual", "지하철 노선도", "map_transit", "map_transit", "", {}),
    ("visual", "아파트 평면도", "plan_floor", "plan_floor", "", {}),
    ("visual", "달 뜬 밤바다", "video_sub", "video_sub", "", {}),
    ("visual", "빨간 자동차", "art_rain", "art_rain", "", {}),
    ("visual", "검은 화면에 초록 글씨", "term_server", "term_server", "", {}),
    ("visual", "물고기 그림", "art_coral", "art_coral", "", {}),
    ("visual", "어두운 배경 코드", "", "code_swift code_sql code_ts", "term_build", {}),
    ("visual", "초록색 배낭", "prod_backpack", "prod_backpack", "", {}),

    # ---- typo: still composing, wrong input source, common misspelling, slip of the finger
    ("typo", "요금ㅍ", "price_cloud", PRICES, "", {"intended": "요금표", "how": "composing"}),
    ("typo", "가곕", "sheet_budget", "sheet_budget", "", {"intended": "가계부", "how": "composing"}),
    ("typo", "반품 젒", "parcel_return", "parcel_return", "cal_month", {"intended": "반품 접수", "how": "composing"}),
    ("typo", "무선 청속", "prod_vacuum", "prod_vacuum", "", {"intended": "무선 청소기", "how": "composing"}),
    ("typo", "제주 여해", "note_trip", "note_trip", "", {"intended": "제주 여행", "how": "composing"}),
    ("typo", "위내시겨", "clinic", "clinic cal_month", "", {"intended": "위내시경", "how": "composing"}),
    ("typo", "dhkdlvkdl", "wifi_note", "wifi_note", "set_router", {"intended": "와이파이", "how": "wrong input source"}),
    ("typo", "wjstp rPdir", "art_lease", "art_lease", "", {"intended": "전세 계약", "how": "wrong input source"}),
    ("typo", "ㅣㅑㅊ둔ㄷ", "rcpt_app", "rcpt_app", "", {"intended": "license", "how": "wrong input source"}),
    ("typo", "김치찌게", "recipe_kimchi", "recipe_kimchi", "", {"intended": "김치찌개", "how": "misspelling"}),
    ("typo", "후쿠오까", "flight_ko", "flight_ko", "", {"intended": "후쿠오카", "how": "misspelling"}),
    ("typo", "당근 케잌", "recipe_cake", "recipe_cake", "", {"intended": "당근 케이크", "how": "misspelling"}),
    ("typo", "환률", "bank_fx", "bank_fx", "", {"intended": "환율", "how": "misspelling"}),
    ("typo", "베포 롤백", "chat_work", "chat_work", "", {"intended": "배포 롤백", "how": "misspelling"}),
    ("typo", "merge confilct", "term_git", "term_git", "", {"intended": "merge conflict", "how": "slip"}),
    ("typo", "건강건진", "health_result", "health_result", "", {"intended": "건강검진", "how": "slip"}),
    ("typo", "배송 조홰", "parcel_ko", "parcel_ko parcel_en", "email_inbox", {"intended": "배송 조회", "how": "slip"}),
    ("typo", "모니커 중고", "chat_market", "chat_market", "", {"intended": "모니터 중고", "how": "slip"}),
]

NEAR = {frozenset(p) for row, below in (("qwertyuiop", "asdfghjkl"), ("asdfghjkl", "zxcvbnm")) for i in range(len(row))
        for p in [(row[i], row[i + 1:i + 2] or row[i]), (row[i], below[i:i + 1] or row[i]), (row[i], below[max(i - 1, 0):max(i - 1, 0) + 1] or row[i])]}
NEAR |= {frozenset(p) for p in zip("zxcvbn", "xcvbnm")}

def ids(s): return [ID[k] for k in s.split()]

def build():
    rows = []
    for n, (typ, text, target, rel, border, extra) in enumerate(Q, 1):
        r = {"id": f"q-{n:03d}", "text": unicodedata.normalize("NFC", text), "type": typ, "relevant": sorted(ids(rel)),
             "borderline": sorted(ids(border)), "target": ID[target] if target else None}
        r.update({k: v for k, v in extra.items() if k != "content"}); rows.append(r)
    return rows

def typo_problem(r):
    a, b = r["intended"], r["text"]; ka, kb = keys(a), keys(b)
    if r["how"] == "composing": return None if any(compose(ka[:-n]) == b for n in (1, 2)) else "is not a half-typed state"
    if r["how"] == "wrong input source": return None if ka == b or compose(a) == b else "is not what the other layout gives"
    if r["how"] == "slip":
        d = [i for i in range(min(len(ka), len(kb))) if ka[i] != kb[i]]
        if len(ka) == len(kb) and len(d) == 1 and frozenset((ka[d[0]].lower(), kb[d[0]].lower())) in NEAR: return None
        if len(ka) == len(kb) and len(d) == 2 and d[1] == d[0] + 1 and ka[d[0]] == kb[d[1]] and ka[d[1]] == kb[d[0]]: return None
        return f"is not one neighbouring key or one swap ({ka} / {kb})"
    return None

def validate(rows):
    docs, bad = {}, []
    for line in open(os.path.join(ROOT, "docs.jsonl"), encoding="utf-8"): d = json.loads(line); docs[d["id"]] = d
    text = {i: " ".join(d["lines"]) + " \n " + " ".join(d["blocks"]) for i, d in docs.items()}
    squash = {i: re.sub(r"\s+", "", t).lower() for i, t in text.items()}
    inv = {v: k for k, v in ID.items()}
    if set(docs) != set(inv): bad.append("docs.jsonl and Order.swift disagree")
    for i, d in docs.items():
        if not os.path.exists(os.path.join(ROOT, d["file"])): bad.append(f"missing file {d['file']}")
        if any(unicodedata.normalize("NFC", l) != l for l in d["lines"]): bad.append(f"{i} not NFC")
    if len({r["text"] for r in rows}) != len(rows): bad.append("a query text occurs twice")
    for r, q in zip(rows, Q):
        name, words = f"{r['id']} {r['type']} '{r['text']}'", r["text"].split()
        if not r["relevant"]: bad.append(f"{name}: no relevant image")
        for i in r["relevant"] + r["borderline"]:
            if i not in docs: bad.append(f"{name}: unknown id {i}")
        if set(r["relevant"]) & set(r["borderline"]): bad.append(f"{name}: image in both lists")
        if r["target"] and r["target"] not in r["relevant"]: bad.append(f"{name}: target not relevant")
        if r["type"] == "exact":
            toks = set(re.split(r"[\s,.:;()|·…‘’「」]+", text[r["target"]].lower()))
            for w in words:
                if w.lower() not in toks: bad.append(f"{name}: '{w}' is not a separate word in the target")
        if r["type"] == "partial" and f" {r['text']} " in f" {text[r['target']]} ": bad.append(f"{name}: stands in the target as it is")
        if r["type"] == "paraphrase":
            for stem in q[5]["content"].split():
                bad += [f"{name}: '{stem}' occurs in {inv[i]}" for i in r["relevant"] if stem.lower() in squash[i]]
        if r["type"] == "descriptive":
            for w in words: bad += [f"{name}: '{w}' occurs in {inv[i]}" for i in r["relevant"] if w.lower() in squash[i]]
        if r["type"] == "crosslingual":
            want = "en" if r["direction"] == "ko-en" else "ko"
            bad += [f"{name}: {inv[i]} is {docs[i]['language']}, not {want}" for i in r["relevant"] if docs[i]["language"] != want]
        if r["type"] == "typo":
            p = typo_problem(r)
            if p: bad.append(f"{name}: {p}")
    return bad, docs, squash, inv

if __name__ == "__main__":
    rows = build()
    with open(os.path.join(ROOT, "queries.jsonl"), "w", encoding="utf-8") as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False) + "\n")
    bad, docs, squash, inv = validate(rows)
    uses = Counter(i for r in rows for i in r["relevant"]); aimed = Counter(r["target"] for r in rows if r["target"])
    print(len(rows), "queries", dict(Counter(r["type"] for r in rows)))
    print("relevant images per query:", dict(sorted(Counter(len(r["relevant"]) for r in rows).items())), " with borderline:", sum(bool(r["borderline"]) for r in rows))
    print("images never relevant:", [inv[i] for i in docs if not uses[i]])
    print("images used most:", [(inv[i], n) for i, n in uses.most_common(6)])
    print("problems:", len(bad)); [print("  ", b) for b in bad]
    if "-v" in sys.argv:      # safety net: images that contain a query word but carry no label
        for r in rows:
            words = [w.lower() for w in (r.get("intended") or r["text"]).split() if len(w) > 1]
            hit = {inv[i]: [w for w in words if w in s] for i, s in squash.items() if i not in r["relevant"] + r["borderline"]}
            hit = {k: v for k, v in hit.items() if v}
            if hit: print(f"{r['id']} {r['type']:12} {r['text']}  ->", ", ".join(f"{k}({'/'.join(v)})" for k, v in hit.items()))
    sys.exit(1 if bad else 0)
