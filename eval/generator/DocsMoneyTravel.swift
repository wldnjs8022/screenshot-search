import AppKit

func pair(_ c: Canvas, _ a: String, _ b: String, _ y: CGFloat, _ x1: CGFloat, _ x2: CGFloat, _ size: CGFloat = 13, _ ca: NSColor = ink, _ cb: NSColor? = nil, w: NSFont.Weight = .regular, wb: NSFont.Weight? = nil, f: Face = .sys, gap: CGFloat = 8) -> CGFloat {
    c.text(a, x1, y, size, ca, w: w, f: f); c.text(b, x2, y, size, cb ?? ca, w: wb ?? w, f: f, align: .right)
    return y + (size * 1.42).rounded() + gap
}
func dashes(_ c: Canvas, _ y: CGFloat, _ x1: CGFloat, _ x2: CGFloat, _ col: NSColor = hex(0xA5A8AE)) { c.line(x1, y, x2, y, col, 1, dash: [4, 3]) }
func bars(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ col: NSColor, seed: UInt64, vertical: Bool = false) {
    var g = Rng(seed); var p: CGFloat = 0
    let len = vertical ? h : w
    while p < len - 3 { let b = (g.range(1, 3.4)).rounded(.up); if vertical { c.rect(x, y + p, w, b, col) } else { c.rect(x + p, y, b, h, col) }; p += b + (g.range(1, 3)).rounded(.up) }
}

// MARK: receipts

func rcptCafe(_ c: Canvas) {
    c.fill(hex(0xDFE1E5)); c.rect(18, 14, c.w - 36, c.h - 28, .white, shadow: 8)
    let a: CGFloat = 40, b = c.w - 40
    c.text("모퉁이커피", c.w / 2, 34, 22, ink, w: .bold, f: .gothic, align: .center)
    c.text("서울시 마포구 가람로 12, 1층", c.w / 2, 70, 12, sub, f: .gothic, align: .center); c.text("대표 오세린   전화 02-000-3318", c.w / 2, 88, 12, sub, f: .gothic, align: .center)
    dashes(c, 116, a, b)
    var y = pair(c, "2026-11-14 08:47", "주문 37번", 126, a, b, 12.5, ink, f: .gothic); dashes(c, y, a, b); y += 12
    c.text("메뉴", a, y, 12, sub, f: .gothic); c.text("수량", 220, y, 12, sub, f: .gothic, align: .center); c.text("금액", b, y, 12, sub, f: .gothic, align: .right); y += 24
    for (n, q, p) in [("아메리카노 (ICE)", "2", "9,000"), ("소금빵", "1", "3,800"), ("바닐라라떼", "1", "5,500")] {
        c.text(n, a, y, 14, ink, f: .gothic); c.text(q, 220, y, 14, ink, f: .gothic, align: .center); c.text(p, b, y, 14, ink, f: .gothic, align: .right); y += 28
    }
    dashes(c, y + 2, a, b); y += 14
    y = pair(c, "합계", "18,300원", y, a, b, 20, ink, w: .bold, gap: 6)
    y = pair(c, "부가세 포함", "1,664", y, a, b, 12.5, sub, f: .gothic); dashes(c, y, a, b); y += 12
    y = pair(c, "신용카드", "솔빛 0000-****-****-0417", y, a, b, 12.5, ink, f: .gothic); y = pair(c, "승인번호", "30418827", y, a, b, 12.5, ink, f: .gothic); y = pair(c, "적립", "183점 (누적 2,940점)", y, a, b, 12.5, ink, f: .gothic)
    dashes(c, y, a, b); c.text("감사합니다. 또 오세요!", c.w / 2, y + 16, 13, ink, f: .gothic, align: .center)
}

func rcptMart(_ c: Canvas) {
    c.fill(.white)
    let a: CGFloat = 24, b = c.w - 24
    c.text("햇살마트 본점", c.w / 2, 20, 20, ink, w: .bold, f: .neo, align: .center); c.text("경기도 하늘시 샘터로 88   031-000-7602", c.w / 2, 52, 11.5, sub, f: .neo, align: .center)
    var y = pair(c, "2026/11/03 19:26", "계산원 04  POS 02", 80, a, b, 12, ink, f: .neo); c.line(a, y, b, y, ink); y += 10
    let items: [(String, String, String)] = [("대파 1단", "1", "2,980"), ("국산콩 두부", "1", "1,990"), ("계란 30구", "1", "7,480"), ("우유 900ml", "2", "5,360"), ("삼겹살 600g", "1", "15,900"), ("주방세제 1L", "1", "4,500"), ("종량제봉투 20L", "1", "490")]
    c.text("상품명", a, y, 12, sub, f: .neo); c.text("수량", 250, y, 12, sub, f: .neo, align: .center); c.text("금액", b, y, 12, sub, f: .neo, align: .right); y += 24
    for (i, k) in items.enumerated() { c.text("\(i + 1). " + k.0, a, y, 14, ink, f: .neo); c.text(k.1, 250, y, 14, ink, f: .neo, align: .center); c.text(k.2, b, y, 14, ink, f: .neo, align: .right); y += 27 }
    c.line(a, y + 4, b, y + 4, ink); y += 14
    y = pair(c, "물품 금액", "38,700", y, a, b, 13.5, ink, f: .neo); y = pair(c, "멤버십 할인", "-2,000", y, a, b, 13.5, hex(0xC4312B), f: .neo)
    y = pair(c, "받을 금액", "36,700원", y, a, b, 21, ink, w: .bold, f: .neo); c.line(a, y, b, y, ink); y += 10
    y = pair(c, "체크카드 (일시불)", "36,700", y, a, b, 12.5, ink, f: .neo); y = pair(c, "승인 번호", "00917345", y, a, b, 12.5, ink, f: .neo)
    y = c.text("교환과 환불은 7일 안에 구매한 매장에서 할 수 있습니다. 신선 식품은 제외됩니다.", a, y + 4, 11.5, sub, f: .neo, width: b - a, wrap: .char)
    bars(c, a + 30, y + 12, b - a - 60, 44, ink, seed: 5); c.text("2611 0319 2600 4021", c.w / 2, y + 60, 11.5, ink, f: .neo, align: .center)
}

func rcptEn(_ c: Canvas) {
    c.fill(hex(0x3A3A3C)); c.rect(16, 14, c.w - 32, c.h - 28, hex(0xFDFCF8))
    let a: CGFloat = 38, b = c.w - 38
    c.text("THE COPPER SPOON", c.w / 2, 34, 17, ink, w: .bold, f: .courier, align: .center); c.text("14 Wharf Lane, Port Alden", c.w / 2, 62, 12, ink, f: .courier, align: .center)
    var y = pair(c, "Table 9", "Server: Ines", 96, a, b, 13, ink, f: .courier, gap: 2); y = pair(c, "Oct 24, 2026", "8:51 PM", y, a, b, 13, ink, f: .courier); dashes(c, y, a, b, ink); y += 12
    for (n, p) in [("1 Grilled salmon", "24.00"), ("1 Mushroom risotto", "19.50"), ("2 House red, glass", "18.00"), ("1 Sparkling water", "4.00")] { y = pair(c, n, p, y, a, b, 13.5, ink, f: .courier) }
    dashes(c, y + 2, a, b, ink); y += 14
    y = pair(c, "Subtotal", "65.50", y, a, b, 13.5, ink, f: .courier, gap: 4); y = pair(c, "Tax", "5.40", y, a, b, 13.5, ink, f: .courier, gap: 6); y = pair(c, "Total", "70.90", y, a, b, 20, ink, w: .bold, f: .courier)
    dashes(c, y, a, b, ink); y += 14
    c.text("Suggested tip", a, y, 13, ink, f: .courier); y += 24
    for (n, p) in [("15%", "9.83"), ("18%", "11.79"), ("20%", "13.10")] { y = pair(c, "  " + n, p, y, a, b, 13, ink, f: .courier, gap: 2) }
    c.text("Thank you for dining with us!", c.w / 2, y + 22, 13, ink, f: .courier, align: .center)
}

func rcptApp(_ c: Canvas) {
    c.fill(hex(0xF3F4F6)); c.rect(80, 30, c.w - 160, c.h - 60, .white, r: 10, stroke: rule)
    let a: CGFloat = 120, b = c.w - 120
    c.rect(a, 60, 44, 44, hex(0x5B4BDB), r: 10); c.symbol("bird.fill", a + 22, 82, 22, .white)
    c.text("Thanks for your purchase", a, 120, 24, ink, w: .bold, f: .avenir); c.text("Order SB-20419 · November 27, 2026", a, 158, 13.5, sub, f: .avenir)
    c.line(a, 190, b, 190, rule)
    var y = pair(c, "Stackbird Pro, lifetime license", "$39.00", 204, a, b, 14.5, ink, f: .avenir); y = pair(c, "VAT (10%)", "$3.90", y, a, b, 14.5, sub, f: .avenir); c.line(a, y, b, y, rule)
    y = pair(c, "Total charged", "$42.90", y + 10, a, b, 17, ink, w: .bold, f: .avenir, gap: 14)
    c.rect(a, y, b - a, 76, hex(0xF4F2FF), r: 8); c.text("License key", a + 18, y + 10, 12.5, sub, f: .avenir); c.text("SBRD-7Q2K-9MXT-19PL", a + 18, y + 34, 18, hex(0x3C2FA8), w: .semibold, f: .mono); y += 92
    c.button("Download for Mac", a, y, 180, 40, hex(0x5B4BDB), .white, r: 8, size: 14, f: .avenir)
    c.text("Paid with card ending in 0000. Need help? Reply to this email.", a, y + 54, 12.5, sub, f: .avenir)
}

// MARK: bank

func bankSend(_ c: Canvas) {
    c.fill(.white); _ = c.phoneBar("6:42", ink)
    c.circle(c.w / 2, 148, 34, hex(0x18A06B)); c.symbol("checkmark", c.w / 2, 148, 28, .white, w: .bold)
    c.text("오세린님에게\n120,000원을 보냈어요", c.w / 2, 206, 24, ink, w: .bold, align: .center, width: nil, lh: 1.4)
    var y: CGFloat = 318
    c.rect(20, y - 16, c.w - 40, 224, hex(0xF6F7F9), r: 14)
    for (a, b) in [("받는 통장", "솔빛은행 000-1234-5678"), ("내 통장", "모래은행 입출금"), ("보낸 시각", "11월 21일 오후 6:42"), ("메모", "하린 생일 선물"), ("수수료", "무료")] { y = pair(c, a, b, y, 40, c.w - 40, 15, sub, ink, gap: 20) }
    c.button("카드로 자랑하기", 20, 600, c.w - 40, 48, hex(0xF1F3F5), ink, r: 12, size: 15); c.button("닫기", 20, 660, c.w - 40, 52, hex(0x18A06B), .white, r: 12, size: 16, w: .semibold)
}

func bankRent(_ c: Canvas) {
    c.fill(hex(0x12161C)); c.rect(0, 0, c.w, 54, hex(0x1A2029)); c.text("모래은행 인터넷뱅킹", 32, 16, 15, .white, w: .bold)
    for (i, t) in ["조회", "이체", "공과금", "예금", "대출"].enumerated() { c.text(t, 500 + CGFloat(i) * 68, 17, 13.5, i == 1 ? hex(0xE8B75A) : hex(0x9AA6B5)) }
    c.symbol("checkmark.circle.fill", 48, 96, 24, hex(0xE8B75A), inner: hex(0x12161C)); c.text("이체가 완료되었습니다", 72, 80, 22, .white, w: .bold)
    let rows = [("출금 계좌", "모래은행 000-22-104477"), ("입금 계좌", "솔빛은행 000-9087-3321"), ("받는 분", "(주)늘빛주택관리"), ("이체 금액", "650,000원"), ("수수료", "0원"), ("내 통장 표시", "12월 월세 302호"), ("거래 일시", "2026.12.01 09:03:22"), ("거래 후 잔액", "1,204,330원")]
    var y: CGFloat = 130
    for (i, r) in rows.enumerated() {
        if i % 2 == 0 { c.rect(32, y, c.w - 64, 38, hex(0x1A2029)) }
        c.text(r.0, 52, y + 9, 14, hex(0x8E9AAA)); c.text(r.1, 230, y + 9, i == 3 ? 16 : 14, i == 3 ? hex(0xE8B75A) : hex(0xE3E8EE), w: i == 3 ? .bold : .regular); y += 38
    }
    c.button("확인증 인쇄", 32, y + 22, 130, 40, hex(0x28313D), .white, r: 6, size: 14); c.button("한 번 더 보내기", 174, y + 22, 150, 40, hex(0xE8B75A), hex(0x1A1400), r: 6, size: 14)
}

func bankCard(_ c: Canvas) {
    c.fill(hex(0xF3F5F9)); _ = c.phoneBar("8:15", ink)
    c.text("12월 15일에 빠져나갈 금액", 24, 64, 15, sub); c.text("1,284,300원", 24, 88, 32, ink, w: .bold); c.text("지난달보다 96,000원 더 썼어요", 24, 138, 14, hex(0xD6453D), w: .medium)
    c.rect(16, 176, c.w - 32, 268, .white, r: 16); c.text("어디에 썼을까요", 36, 194, 16, ink, w: .semibold)
    let cat: [(String, String, CGFloat, UInt32)] = [("쇼핑", "533,800원", 1, 0x5B6CFF), ("식비", "412,000원", 0.77, 0xFF9F43), ("기타", "200,000원", 0.37, 0x9AA5B4), ("교통", "86,500원", 0.16, 0x2EB67D), ("구독", "52,000원", 0.1, 0xE05299)]
    var y: CGFloat = 230
    for k in cat { c.text(k.0, 36, y, 14, ink); c.rect(82, y + 5, 190, 10, hex(0xEEF1F5), r: 5); c.rect(82, y + 5, 190 * k.2, 10, hex(k.3), r: 5); c.text(k.1, c.w - 36, y, 14, ink, w: .medium, align: .right); y += 40 }
    c.rect(16, 460, c.w - 32, 236, .white, r: 16); c.text("최근 결제", 36, 478, 16, ink, w: .semibold); y = 512
    for (n, d, p) in [("모퉁이커피", "11월 30일", "4,500원"), ("온담서점", "11월 29일 · 할부 3개월", "87,000원"), ("하늘버스", "11월 29일", "1,500원"), ("보라약국", "11월 28일", "12,300원")] { c.text(n, 36, y, 14, ink); c.text(d, 36, y + 20, 11.5, sub); c.text(p, c.w - 36, y + 6, 14, ink, w: .medium, align: .right); y += 45 }
}

func bankFx(_ c: Canvas) {
    c.fill(.white); c.text("오늘의 환율", 32, 26, 24, ink, w: .bold); c.text("12월 21일 14:00 고시 · 솔빛은행", 32, 62, 13, sub)
    let rows = [["통화", "매매 기준율", "현찰 살 때", "송금 보낼 때", "전일 대비"], ["미국 USD", "1,382.50", "1,406.69", "1,396.00", "▲ 4.20"], ["일본 JPY 100", "905.21", "921.05", "914.08", "▼ 1.35"], ["유럽 EUR", "1,498.30", "1,528.11", "1,513.28", "▲ 6.10"], ["중국 CNY", "190.77", "200.30", "192.67", "▲ 0.44"], ["베트남 VND 100", "5.44", "6.08", "5.49", "– 0.00"]]
    c.table(32, 96, [180, 145, 145, 145, 125], rows, rowH: 38, size: 14, fg: ink, head: sub, headBg: hex(0xF4F6FA), grid: rule, align: [.left, .right, .right, .right, .right]) { r, col, s in
        guard r > 0, col == 4 else { return nil }
        return s.hasPrefix("▲") ? hex(0xD6352B) : (s.hasPrefix("▼") ? hex(0x1F5FD6) : hex(0x8A8F98))
    }
    c.text("미국 USD 최근 3개월", 32, 346, 14, ink, w: .semibold); c.rect(32, 374, 740, 130, hex(0xF8FAFD), r: 8)
    var g = Rng(77), v: CGFloat = 60, pts: [(CGFloat, CGFloat)] = []
    for i in 0..<60 { v += g.range(-7, 7.6); v = min(108, max(18, v)); pts.append((48 + CGFloat(i) * 12, 504 - v)) }
    c.poly(pts, stroke: hex(0x2F6BFF), lw: 2, close: false)
    c.button("환율 우대 90% 쿠폰 받기", 32, 520, 220, 40, hex(0x2F6BFF), .white, r: 8, size: 14)
}

// MARK: travel

func flightKo(_ c: Canvas) {
    c.fill(hex(0xEEF3F8)); c.rect(24, 22, c.w - 48, c.h - 44, .white, r: 12, shadow: 10); c.rect(24, 22, c.w - 48, 56, hex(0x0F4C81), r: 12); c.rect(24, 60, c.w - 48, 18, hex(0x0F4C81))
    c.symbol("airplane", 54, 50, 18, .white); c.text("한별항공", 74, 38, 17, .white, w: .bold); c.text("예약 번호 K7Q2MX", c.w - 48, 40, 14, .white, w: .medium, align: .right)
    c.text("탑승객  김도윤 (KIM/DOYUN)", 48, 94, 14, sub)
    func leg(_ y: CGFloat, _ label: String, _ date: String, _ a: (String, String, String), _ b: (String, String, String), _ no: String, _ seat: String) {
        c.rect(48, y, c.w - 96, 142, hex(0xF7FAFD), r: 10, stroke: hex(0xDCE6F0)); c.button(label, 64, y + 14, 52, 22, hex(0x0F4C81), .white, r: 11, size: 11.5); c.text(date, 126, y + 15, 13.5, ink, w: .medium)
        c.text(a.0, 64, y + 48, 26, ink, w: .bold); c.text(a.1 + " " + a.2, 64, y + 88, 14, sub); c.text(b.0, 300, y + 48, 26, ink, w: .bold); c.text(b.1 + " " + b.2, 300, y + 88, 14, sub)
        c.arrow(170, y + 68, 280, y + 68, hex(0x9DB4CB), 1.5)
        c.text("편명", 500, y + 22, 12, sub); c.text(no, 600, y + 20, 14, ink, w: .semibold); c.text("좌석", 500, y + 52, 12, sub); c.text(seat, 600, y + 50, 14, ink, w: .semibold); c.text("맡기는 짐", 500, y + 82, 12, sub); c.text("15kg 1개", 600, y + 80, 14, ink, w: .semibold); c.text("등급", 500, y + 112, 12, sub); c.text("일반석", 600, y + 110, 14, ink, w: .semibold)
    }
    leg(124, "가는 편", "2027년 1월 9일 (토)", ("08:25", "인천", "ICN"), ("09:50", "후쿠오카", "FUK"), "HB204", "14A"); leg(280, "오는 편", "2027년 1월 12일 (화)", ("19:10", "후쿠오카", "FUK"), ("20:45", "인천", "ICN"), "HB205", "15C")
    c.text("총액 284,600원 (세금 포함)", 48, 440, 16, ink, w: .bold); c.text("출발 60분 전에 수속을 마감합니다. 여권 유효 기간이 6개월 이상 남았는지 확인하세요.", 48, 468, 12.5, sub)
}

func flightEn(_ c: Canvas) {
    c.fill(hex(0x0B1530)); c.rect(26, 26, c.w - 52, c.h - 52, .white, r: 16); c.gradient(26, 26, c.w - 52, 60, [hex(0x5A2FC2), hex(0x2F7DE0)], r: 16, horizontal: true); c.rect(26, 72, c.w - 52, 14, .white)
    c.text("NORTHVALE AIR", 50, 38, 16, .white, w: .heavy, track: 1.5); c.text("Boarding pass", c.w - 50, 38, 16, .white, w: .semibold, align: .right)
    c.text("ICN", 50, 96, 46, ink, w: .heavy); c.text("Seoul Incheon", 50, 158, 13, sub); c.text("LIS", 270, 96, 46, ink, w: .heavy); c.text("Lisbon", 270, 158, 13, sub); c.symbol("airplane", 208, 130, 22, hex(0x5A2FC2))
    let f: [(String, String, CGFloat, CGFloat)] = [("Passenger", "KIM / DOYUN", 50, 200), ("Flight", "NV 817", 220, 200), ("Date", "14 MAR 2027", 330, 200), ("Boarding", "10:35", 50, 256), ("Gate", "B12", 150, 256), ("Seat", "31K", 230, 256), ("Zone", "3", 310, 256), ("Class", "Economy", 370, 256)]
    for (a, b, x, y) in f { c.text(a, x, y, 11.5, sub); c.text(b, x, y + 17, 17, ink, w: .bold) }
    c.text("Gate closes 15 minutes before departure", 50, 312, 12, hex(0xC0392B), w: .medium)
    c.line(560, 90, 560, c.h - 36, hex(0xB9C0CC), 1.5, dash: [6, 5]); c.qr(600, 108, 170, ink, seed: 9); c.text("NV817 31K", 685, 290, 13, ink, w: .semibold, f: .mono, align: .center)
}

func hotelKo(_ c: Canvas) {
    c.fill(.white); c.gradient(0, 0, c.w, 150, [hex(0x8CC8E8), hex(0xE8F3F7)]); c.rect(0, 110, c.w, 40, hex(0x3E8FB8)); c.poly([(560, 110), (560, 40), (700, 40), (700, 110)], fill: hex(0xF7F3EA)); for r in 0..<3 { for k in 0..<5 { c.rect(572 + CGFloat(k) * 25, 50 + CGFloat(r) * 19, 14, 11, hex(0x7FA7BD)) } }
    c.text("예약이 확정되었습니다", 32, 172, 24, ink, w: .bold); c.text("바다결 호텔 속초", 32, 210, 18, hex(0x1F6E96), w: .semibold); c.text("강원도 속초시 해맞이길 210 · 033-000-5520", 32, 238, 13, sub)
    let cells: [(String, String, String)] = [("체크인", "12월 24일 (목)", "오후 3시부터"), ("체크아웃", "12월 26일 (토)", "오전 11시까지"), ("객실", "오션뷰 더블", "2박 · 성인 2명"), ("결제 금액", "398,000원", "현장에서 추가 요금 없음")]
    for (i, k) in cells.enumerated() { let x = 32 + CGFloat(i) * 192; c.rect(x, 276, 180, 104, hex(0xF5F9FB), r: 10); c.text(k.0, x + 14, 288, 12.5, sub); c.text(k.1, x + 14, 310, 16.5, ink, w: .bold); c.text(k.2, x + 14, 344, 12.5, sub) }
    var y: CGFloat = 400
    for t in ["조식 2인 포함 (07:00 – 10:00, 2층 식당)", "승용차 한 대 무료로 세울 수 있음", "12월 21일까지 무료로 취소할 수 있습니다"] { c.symbol("checkmark.circle.fill", 42, y + 10, 14, hex(0x2BA36B), inner: .white); c.text(t, 60, y, 14, ink); y += 28 }
    c.button("예약 바꾸기", 32, y + 12, 130, 40, hex(0x1F6E96), .white, r: 8, size: 14); c.button("길 찾기", 174, y + 12, 100, 40, .white, hex(0x1F6E96), r: 8, size: 14, stroke: hex(0x1F6E96))
}

func miniMap(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    c.clip(x, y, w, h, r: 10) {
        c.rect(x, y, w, h, hex(0xEDEBE3)); c.poly([(x + w * 0.55, y), (x + w, y), (x + w, y + h), (x + w * 0.75, y + h), (x + w * 0.62, y + h * 0.5)], fill: hex(0xA9D3E6))
        for i in 0..<4 { c.line(x, y + 20 + CGFloat(i) * 38, x + w * 0.6, y + 12 + CGFloat(i) * 40, .white, 7) }; for i in 0..<3 { c.line(x + 26 + CGFloat(i) * 52, y, x + 40 + CGFloat(i) * 46, y + h, .white, 6) }
        c.symbol("mappin.circle.fill", x + w * 0.5, y + h * 0.48, 26, hex(0xE0483E), inner: .white)
    }
}

func hotelEn(_ c: Canvas) {
    c.fill(hex(0xFAF8F4)); c.text("You’re all set, Doyun!", 36, 28, 26, ink, w: .bold, f: .serif); c.text("Confirmation HLI-55102 was sent to your inbox.", 36, 68, 14, sub)
    c.rect(36, 106, c.w - 72, 330, .white, r: 12, stroke: rule); c.text("Harbor Lantern Inn", 60, 126, 20, ink, w: .semibold, f: .serif); c.text("27 Quay Street, Lisbon", 60, 156, 13.5, sub)
    miniMap(c, c.w - 280, 126, 220, 150)
    var y: CGFloat = 196
    for (a, b) in [("Check-in", "Fri, Mar 19 after 3 PM"), ("Check-out", "Sun, Mar 21 by 11 AM"), ("Room", "Queen room with balcony"), ("Guests", "2 adults, 2 nights"), ("Total", "EUR 246.00")] { c.text(a, 60, y, 14, sub); c.text(b, 160, y, 14.5, ink, w: .medium); y += 32 }
    c.text("Free cancellation until March 16. Breakfast is not included.", 60, y + 18, 13.5, hex(0x2F7D52)); c.line(60, y + 6, c.w - 60, y + 6, rule)
    c.button("Manage stay", 36, 456, 140, 42, hex(0x1E3A34), .white, r: 21, size: 14); c.button("Contact the inn", 188, 456, 150, 42, .white, hex(0x1E3A34), r: 21, size: 14, stroke: hex(0x1E3A34))
}

func trainKo(_ c: Canvas) {
    c.fill(hex(0x1D4E89)); c.text("승차권 1매", c.w / 2, 28, 18, .white, w: .bold, align: .center); c.rect(20, 70, c.w - 40, c.h - 96, .white, r: 14)
    c.text("2026년 12월 31일 (목)", c.w / 2, 90, 15, sub, align: .center)
    c.text("서울", 96, 122, 28, ink, w: .bold, align: .center); c.text("부산", c.w - 96, 122, 28, ink, w: .bold, align: .center); c.arrow(150, 143, c.w - 150, 143, hex(0x9DB4CB), 2); c.text("09:12", 96, 166, 20, hex(0x1D4E89), w: .semibold, align: .center); c.text("11:48", c.w - 96, 166, 20, hex(0x1D4E89), w: .semibold, align: .center)
    c.line(40, 212, c.w - 40, 212, hex(0xD5DBE3), 1, dash: [5, 4])
    let f = [("열차", "빠른열차 117"), ("호차 · 좌석", "7호차 12D (창가)"), ("승객", "어른 1명"), ("운임", "59,800원")]
    var y: CGFloat = 228
    for (a, b) in f { y = pair(c, a, b, y, 44, c.w - 44, 15, sub, ink, wb: .semibold, gap: 10) }
    c.qr(c.w / 2 - 80, y + 14, 160, ink, seed: 31); c.text("출발 3분 전까지 승강장으로 와 주세요", c.w / 2, y + 190, 12.5, sub, align: .center)
}

func noteTrip(_ c: Canvas) {
    c.fill(.white); c.rect(0, 0, 230, c.h, hex(0xF4F1EA)); c.lights(20, 22); c.line(230, 0, 230, c.h, hex(0xDDD7C9))
    let list = [("제주 3박 4일", "첫째 날 공항에서 렌터카"), ("읽을 책", "느린 도시 산책, 바다의 문장"), ("장 볼 것", "양파, 식초, 키친타월"), ("면접 준비", "자기소개 1분으로 줄이기"), ("집들이 메뉴", "잡채, 감바스, 샐러드")]
    for (i, k) in list.enumerated() { let y = 50 + CGFloat(i) * 60; if i == 0 { c.rect(10, y - 4, 210, 54, hex(0xF6D56B), r: 7) }; c.text(k.0, 22, y + 2, 13.5, ink, w: .semibold); c.text(k.1, 22, y + 23, 12, hex(0x7A7362), width: 196, one: true) }
    c.text("2026년 12월 8일 오후 10:14", 540, 20, 11.5, hex(0xA9A9A9), align: .center); c.text("제주 3박 4일", 262, 48, 26, ink, w: .bold)
    let body: [(String, Bool)] = [("첫째 날", true), ("공항에서 렌터카 찾기 → 점심 고기국수 → 협재 해변 산책", false), ("둘째 날", true), ("한라산 영실 코스. 등산화랑 초콜릿 꼭 챙기기!", false), ("셋째 날", true), ("우도 가는 배 10:30, 땅콩 아이스크림 🍦, 저녁은 흑돼지", false), ("넷째 날", true), ("동문시장에서 선물 사고 저녁 비행기로 돌아오기", false), ("챙길 것", true), ("우비, 보조 배터리, 멀미약, 수영복", false)]
    var y: CGFloat = 98
    for (s, h) in body { y = c.text(s, 262, y, h ? 16 : 15, h ? hex(0xB8860B) : ink, w: h ? .bold : .regular, width: 540) + (h ? 2 : 14) }
}

// MARK: parcels

func timeline(_ c: Canvas, _ x: CGFloat, _ y0: CGFloat, _ items: [(String, String)], _ tint: NSColor, step: CGFloat = 58, size: CGFloat = 15) {
    for (i, k) in items.enumerated() {
        let y = y0 + CGFloat(i) * step
        if i < items.count - 1 { c.line(x, y + 10, x, y + step + 6, hex(0xD5DAE1), 2) }
        c.circle(x, y + 10, i == 0 ? 7 : 5, i == 0 ? tint : hex(0xC3CAD3))
        c.text(k.0, x + 22, y - 1, size, i == 0 ? ink : hex(0x4B5563), w: i == 0 ? .semibold : .regular); c.text(k.1, x + 22, y + 21, 12.5, sub)
    }
}

func parcelKo(_ c: Canvas) {
    c.fill(.white); c.symbol("chevron.left", 22, 30, 16, ink); c.text("배송 조회", c.w / 2, 18, 17, ink, w: .bold, align: .center)
    c.rect(20, 60, c.w - 40, 128, hex(0xFFF4E5), r: 14); c.symbol("shippingbox.fill", c.w - 62, 124, 36, hex(0xF08A24)); c.text("오늘 오후 2~4시에 도착해요", 38, 78, 19, ink, w: .bold); c.text("늘찬택배 · 기사 010-0000-8812", 38, 112, 13.5, sub); c.text("운송장 번호 6821-0000-4417", 38, 138, 13.5, sub)
    timeline(c, 44, 220, [("배달을 시작했습니다", "12월 21일 07:40 · 마포 3구역"), ("동네 터미널에 도착했습니다", "12월 21일 03:15 · 서울 서부"), ("큰 터미널에서 출발했습니다", "12월 20일 21:02 · 대전 허브"), ("물건을 넘겨받았습니다", "12월 20일 17:30 · 부산 사상")], hex(0xF08A24))
    c.line(20, 462, c.w - 20, 462, rule); c.text("받는 곳", 24, 478, 13.5, sub); c.text("문 앞에 놓아 주세요", c.w - 24, 478, 14, ink, align: .right); c.text("상품", 24, 508, 13.5, sub); c.text("원목 독서대 외 1개", c.w - 24, 508, 14, ink, align: .right)
    c.button("받는 곳 바꾸기", 20, 550, c.w - 40, 46, hex(0xF08A24), .white, r: 10, size: 15)
}

func parcelEn(_ c: Canvas) {
    c.fill(hex(0xF7F8FA)); c.rect(0, 0, c.w, 56, hex(0x1F2A44)); c.symbol("shippingbox.fill", 40, 28, 17, hex(0xF9C846)); c.text("Swiftlane Parcel", 62, 17, 16, .white, w: .bold, f: .helv); c.text("Track    Ship    Help", c.w - 36, 18, 14, hex(0xB9C3D9), f: .helv, align: .right)
    c.text("Out for delivery", 36, 82, 28, ink, w: .bold, f: .helv); c.text("Estimated arrival: today by 8 PM", 36, 122, 15, hex(0x1D7F4F), w: .bold, f: .helv); c.text("Tracking number  SL 4471 0000 9920 KR", 36, 148, 13.5, sub, f: .helv)
    c.rect(36, 186, c.w - 72, 8, hex(0xDFE4EC), r: 4); c.rect(36, 186, (c.w - 72) * 0.8, 8, hex(0x2FA36B), r: 4)
    c.rect(36, 214, c.w - 72, 300, .white, r: 10, stroke: rule)
    timeline(c, 66, 236, [("On the vehicle for delivery", "Dec 21, 7:12 AM · Riverton depot"), ("Cleared customs", "Dec 20, 4:40 PM · Incheon"), ("Arrived at sorting facility", "Dec 20, 9:05 AM · Incheon"), ("Departed origin country", "Dec 18, 11:51 PM · Oakhaven"), ("Picked up from sender", "Dec 17, 3:20 PM · Oakhaven")], hex(0x2FA36B), step: 54, size: 14.5)
}

func parcelReturn(_ c: Canvas) {
    c.fill(hex(0xF5F6F8)); c.rect(0, 0, c.w, 178, .white); c.symbol("arrow.uturn.backward.circle.fill", 44, 56, 32, hex(0x6A5ACD), inner: .white); c.text("반품 신청이 접수되었어요", 72, 34, 20, ink, w: .bold); c.text("기사님이 12월 23일에 가지러 갑니다", 72, 66, 14, sub)
    c.rect(24, 98, 60, 60, hex(0x2C3A5E), r: 8); c.poly([(38, 112), (54, 106), (70, 112), (66, 150), (42, 150)], fill: hex(0x44578A)); c.line(54, 108, 54, 150, hex(0x9FB0D8), 1.5)
    c.text("겨울 패딩 조끼", 98, 104, 15, ink, w: .medium); c.text("남색 · M · 1개", 98, 128, 13, sub)
    c.rect(0, 190, c.w, 88, .white); c.text("보내는 까닭", 24, 204, 13, sub); c.text("생각보다 작아요. 어깨가 꽉 낍니다.", 24, 230, 15, ink)
    c.rect(0, 290, c.w, 178, .white); c.text("환불 예정", 24, 304, 16, ink, w: .bold)
    var y = pair(c, "상품 금액", "45,000원", 338, 24, c.w - 24, 14.5, sub, ink); y = pair(c, "반품 배송비", "-3,000원", y, 24, c.w - 24, 14.5, sub, hex(0xD6453D)); c.line(24, y, c.w - 24, y, rule); y = pair(c, "돌려받는 금액", "42,000원", y + 10, 24, c.w - 24, 17, ink, hex(0x6A5ACD), w: .bold)
    c.text("카드 취소까지 영업일 기준 3~5일이 걸립니다. 상자 겉면에 ‘반품’이라고 적어 주세요.", 24, 484, 12.5, sub, width: c.w - 48, wrap: .char)
    c.button("신청 취소", 24, 536, 120, 44, .white, ink, r: 10, size: 14.5, stroke: hex(0xD3D7DE)); c.button("확인", 156, 536, c.w - 180, 44, hex(0x6A5ACD), .white, r: 10, size: 14.5)
}

// MARK: recipes

func recipeKimchi(_ c: Canvas) {
    c.fill(.white); c.text("오늘도 집밥", 40, 22, 14, hex(0xC2452D), w: .bold); c.line(0, 54, c.w, 54, rule)
    c.text("돼지고기 김치찌개 (2인분)", 40, 74, 27, ink, w: .bold); c.text("30분 · 쉬움 · 조회 12,408", 40, 116, 13.5, sub)
    c.rect(600, 76, 230, 170, hex(0xF6E7DD), r: 12); c.ellipse(630, 112, 170, 108, hex(0x33302E)); c.ellipse(644, 120, 142, 84, hex(0xD5472A)); c.rect(684, 140, 26, 18, hex(0xFFF6E6), r: 3); c.rect(718, 156, 26, 18, hex(0xFFF6E6), r: 3); c.ellipse(670, 168, 22, 8, hex(0x6BA352)); c.ellipse(742, 138, 20, 8, hex(0x6BA352))
    c.text("재료", 40, 152, 18, hex(0xC2452D), w: .bold)
    let ing = [("신김치", "300g"), ("돼지 앞다리살", "200g"), ("두부", "반 모"), ("대파", "한 대"), ("고춧가루", "1큰술"), ("다진 마늘", "1큰술"), ("쌀뜨물", "500ml"), ("국간장", "반 큰술")]
    for (i, k) in ing.enumerated() { let x: CGFloat = i < 4 ? 40 : 320, y = 186 + CGFloat(i % 4) * 30; _ = pair(c, k.0, k.1, y, x, x + 230, 14.5, ink, sub); c.line(x, y + 25, x + 230, y + 25, hex(0xEFEFEF)) }
    c.text("만드는 법", 40, 324, 18, hex(0xC2452D), w: .bold); var y: CGFloat = 358
    let steps = ["냄비에 고기를 넣고 겉면이 하얗게 익을 때까지 볶는다.", "김치와 고춧가루, 마늘을 넣고 3분 더 볶는다.", "쌀뜨물을 붓고 뚜껑을 덮어 중불에서 15분 끓인다.", "두부와 대파를 올리고 5분 더 끓인 뒤 국간장으로 간을 맞춘다."]
    for (i, s) in steps.enumerated() { c.circle(53, y + 11, 13, hex(0xC2452D)); c.text("\(i + 1)", 53, y + 2, 13, .white, w: .bold, align: .center); y = c.text(s, 78, y, 15.5, ink, width: 740) + 14 }
    c.rect(40, y + 6, c.w - 80, 46, hex(0xFFF7E8), r: 8); c.text("신맛이 강하면 설탕을 반 작은술 넣어 보세요. 다음 날 데워 먹으면 더 맛있어요.", 58, y + 19, 14, hex(0x7A5A1E))
}

func recipePasta(_ c: Canvas) {
    c.fill(hex(0xFFFDF5)); c.text("Lemon Garlic Spaghetti", 44, 30, 32, ink, w: .bold, f: .serif); c.text("Serves 2  ·  20 minutes  ·  Vegetarian", 44, 80, 14, sub, f: .serif)
    c.circle(700, 116, 74, hex(0xE9E4D6)); c.circle(700, 116, 60, .white); var g = Rng(4)
    for _ in 0..<26 { let a = g.range(0, 6.28), r = g.range(12, 44); c.arc(700 + cos(a) * 8, 116 + sin(a) * 8, r, a, a + 2.4, hex(0xEBC55B), 3) }; c.ellipse(676, 96, 24, 16, hex(0xF7E04B)); c.circle(724, 128, 5, hex(0x5E9E4B)); c.circle(706, 142, 4, hex(0x5E9E4B)); c.circle(690, 128, 4, hex(0xD4502F))
    c.text("Ingredients", 44, 124, 19, hex(0x9A6B00), w: .semibold, f: .serif); var y: CGFloat = 160
    for s in ["200 g spaghetti", "3 cloves garlic, thinly sliced", "1 lemon, zest and juice", "40 g hard cheese, grated", "4 tablespoons olive oil", "A pinch of chili flakes"] { c.circle(50, y + 11, 2.5, hex(0x9A6B00)); c.text(s, 62, y, 15, ink, f: .serif); y += 27 }
    c.text("Method", 44, y + 14, 19, hex(0x9A6B00), w: .semibold, f: .serif); y += 50
    for (i, s) in ["Boil the spaghetti in well salted water until just tender.", "Meanwhile fry the garlic gently in the oil. Do not let it brown.", "Save a cup of the cooking water, then drain the pasta.", "Toss everything with the lemon and cheese, loosening with the saved water until glossy."].enumerated() { c.text("\(i + 1).", 44, y, 15, hex(0x9A6B00), w: .bold, f: .serif); y = c.text(s, 68, y, 15, ink, f: .serif, width: 700) + 8 }
}

func recipeCake(_ c: Canvas) {
    c.fill(hex(0x201A17)); c.text("당근 케이크", 40, 30, 30, hex(0xFFD9B0), w: .bold); c.text("지름 18cm 원형 틀 1개", 40, 74, 14, hex(0xA8958A))
    c.rect(40, 110, 270, 388, hex(0x2C2420), r: 12); c.text("준비물", 60, 126, 16, hex(0xFF9D5C), w: .bold); var y: CGFloat = 160
    for (a, b) in [("박력분", "180g"), ("당근", "200g"), ("달걀", "3개"), ("식용유", "150ml"), ("황설탕", "140g"), ("계핏가루", "2작은술"), ("베이킹파우더", "6g"), ("호두", "60g"), ("크림치즈", "200g"), ("버터", "50g")] { y = pair(c, a, b, y, 60, 290, 14.5, hex(0xE8DCD3), hex(0xB9A79B), gap: 11) }
    let s = ["오븐을 170도로 미리 데우고 틀에 종이를 깐다.", "당근은 가늘게 채 썰고 호두는 굵게 다진다.", "달걀과 황설탕을 섞은 뒤 식용유를 조금씩 넣으며 젓는다.", "가루는 두 번 체에 쳐서 넣고 주걱으로 가볍게 섞는다.", "40분 굽는다. 꼬치로 찔러 반죽이 묻지 않으면 꺼낸다.", "완전히 식힌 다음 크림치즈와 버터를 섞은 크림을 바른다."]
    y = 116; for (i, t) in s.enumerated() { c.text("\(i + 1)", 340, y, 20, hex(0xFF9D5C), w: .bold); y = c.text(t, 366, y + 3, 15, hex(0xE8DCD3), width: 350, lh: 1.5, wrap: .char) + 14 }
}
