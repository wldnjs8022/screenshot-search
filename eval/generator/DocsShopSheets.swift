import AppKit

// MARK: product pages

func stars(_ c: Canvas, _ x: CGFloat, _ y: CGFloat, _ n: Int, _ col: NSColor = hex(0xF5A623)) { for i in 0..<5 { c.symbol("star.fill", x + CGFloat(i) * 16, y, 12, i < n ? col : hex(0xDDE0E5)) } }

func prodVacuum(_ c: Canvas) {
    c.fill(.white); c.text("홈 > 생활가전 > 청소", 40, 20, 12.5, sub); c.rect(40, 50, 430, 500, hex(0xF3F5F8), r: 12)
    c.line(330, 110, 210, 470, hex(0xB9C1CC), 12); c.rect(296, 84, 74, 118, hex(0x39424E), r: 18); c.rect(306, 128, 54, 58, hex(0x8FD0E8, 0.8), r: 8); c.poly([(340, 86), (396, 96), (392, 160), (366, 152)], stroke: hex(0x39424E), lw: 12, close: false); c.rect(130, 462, 150, 30, hex(0x39424E), r: 10); c.rect(140, 486, 130, 10, hex(0xE4572E), r: 4)
    c.text("가벼운 무선청소기 V12", 510, 54, 26, ink, w: .bold); stars(c, 518, 108, 5); c.text("4.7 (후기 1,832개)", 604, 98, 13.5, sub)
    c.text("21%", 510, 132, 28, hex(0xE4572E), w: .bold); c.text("259,000원", 576, 132, 28, ink, w: .bold); c.text("329,000원", 728, 146, 14, hex(0xA8AEB7), strike: true)
    c.line(510, 188, 960, 188, rule); var y: CGFloat = 204
    for (a, b) in [("흡입력", "210W, 5단계 조절"), ("사용 시간", "한 번 충전하면 최대 60분"), ("무게", "본체 1.4kg"), ("구성품", "벽걸이 거치대, 틈새 노즐, 침구 노즐"), ("배송", "무료 · 내일(수) 도착 예정")] { c.text(a, 510, y, 14, sub); c.text(b, 610, y, 14.5, ink); y += 34 }
    c.line(510, y + 4, 960, y + 4, rule); c.text("색상", 510, y + 20, 14, sub); for (i, k) in [0x39424E, 0xE9E4DA, 0x8A9A7B].enumerated() { c.circle(624 + CGFloat(i) * 40, y + 31, 13, hex(UInt32(k)), stroke: i == 0 ? hex(0xE4572E) : hex(0xC9CED6), lw: i == 0 ? 2.5 : 1) }
    c.button("장바구니 담기", 510, y + 66, 200, 52, .white, ink, r: 8, size: 15, stroke: hex(0xC9CED6)); c.button("바로 구매", 722, y + 66, 238, 52, hex(0xE4572E), .white, r: 8, size: 16, w: .bold)
}

func prodChair(_ c: Canvas) {
    c.fill(hex(0xFCFCFA)); c.rect(560, 40, 400, 480, hex(0xEDEFEA), r: 4); let k = hex(0x2B2F33)
    c.rect(680, 80, 160, 190, hex(0xC9D0D2), r: 26, stroke: k, lw: 6); for i in 0..<9 { c.line(692, 100 + CGFloat(i) * 18, 828, 100 + CGFloat(i) * 18, hex(0x8D979B), 1.2) }; for i in 0..<8 { c.line(700 + CGFloat(i) * 17, 90, 700 + CGFloat(i) * 17, 260, hex(0x8D979B), 1.2) }
    c.rect(736, 268, 48, 40, k); c.rect(664, 300, 192, 40, k, r: 14); c.poly([(664, 300), (644, 300), (644, 236), (690, 236)], stroke: k, lw: 8, close: false); c.poly([(856, 300), (876, 300), (876, 236), (830, 236)], stroke: k, lw: 8, close: false); c.rect(752, 340, 16, 76, hex(0x6C757A)); for x in [660, 710, 810, 860] as [CGFloat] { c.line(760, 416, x, 446, k, 8); c.circle(x, 454, 9, k) }; c.circle(760, 456, 9, k)
    c.text("나무결가구", 40, 36, 14, hex(0x7A6F5D), w: .semibold); c.text("그물망 등받이\n사무용 의자", 40, 66, 34, ink, w: .bold, lh: 1.3); c.text("오래 앉아 일하는 사람을 위해 허리 받침과 팔걸이를 따로 움직일 수 있게 만들었습니다.", 40, 172, 16, hex(0x4B5563), width: 440, lh: 1.6)
    var y: CGFloat = 252; for t in ["허리 받침 높이 6단계", "팔걸이 앞뒤·좌우·위아래·회전", "등받이 100도에서 135도까지", "견디는 무게 130kg"] { c.rect(40, y + 7, 6, 6, hex(0x7A6F5D)); c.text(t, 58, y, 15, ink); y += 30 }
    c.text("189,000원", 40, y + 24, 30, ink, w: .bold); c.text("배송비 15,000원 · 조립은 직접 하셔야 합니다 (약 20분)", 40, y + 70, 13.5, sub); c.button("장바구니", 40, y + 104, 180, 48, hex(0x2B2F33), .white, r: 4, size: 15); c.button("매장에서 앉아 보기", 232, y + 104, 180, 48, nil, ink, r: 4, size: 15, stroke: hex(0x2B2F33))
}

func prodBackpack(_ c: Canvas) {
    let y0 = c.browser(["Ridgeline 38L Backpack", "Trail shoes", "Cart (1)"], active: 0, url: "ridgeline-outdoor.example/packs/38l"); c.rect(0, y0 + 1, c.w, c.h - y0 - 1, .white)
    c.rect(40, y0 + 28, 420, 460, hex(0xEFF2EC)); let g = hex(0x5B7A4B), d = hex(0x3F5834)
    c.poly([(190, 170), (200, 140), (300, 140), (310, 170)], stroke: d, lw: 9, close: false, smooth: true); c.rect(140, 164, 220, 340, g, r: 60); c.rect(140, 164, 220, 96, d, r: 48); c.rect(170, 330, 160, 130, hex(0x6D8E5B), r: 18, stroke: d, lw: 3); c.line(182, 362, 318, 362, hex(0xE7D8A8), 4); c.rect(214, 246, 14, 60, hex(0xE7D8A8), r: 3); c.rect(272, 246, 14, 60, hex(0xE7D8A8), r: 3); c.rect(120, 360, 26, 90, d, r: 10); c.rect(354, 360, 26, 90, d, r: 10)
    c.text("Ridgeline 38L Hiking Backpack", 500, y0 + 36, 25, ink, w: .bold, f: .helv); stars(c, 508, y0 + 88, 5); c.text("4.6 (412 reviews)", 594, y0 + 78, 13.5, sub, f: .helv); c.text("$128.00", 500, y0 + 108, 28, ink, w: .bold, f: .helv)
    var y = y0 + 162; for t in ["Water-resistant fabric with a rain cover included", "Padded sleeve fits a 16-inch laptop", "Hip belt with two zip pockets", "Weighs 1.2 kg"] { c.symbol("checkmark", 508, y + 11, 11, g, w: .bold); c.text(t, 526, y, 15, ink, f: .helv); y += 30 }
    c.text("Color: Moss green", 500, y + 14, 14, sub, f: .helv); for (i, k) in [0x5B7A4B, 0x2F3E55, 0xB5562F].enumerated() { c.circle(514 + CGFloat(i) * 40, y + 54, 14, hex(UInt32(k)), stroke: i == 0 ? ink : hex(0xC9CED6), lw: i == 0 ? 2.5 : 1) }
    c.button("Add to cart", 500, y + 92, 220, 50, d, .white, r: 25, size: 16, w: .bold, f: .helv); c.text("Free returns within 30 days", 740, y + 106, 13.5, sub, f: .helv)
}

func prodKettle(_ c: Canvas) {
    c.fill(hex(0xF4F3F0)); let l = hex(0xB9B5AC), m = hex(0xA39F96)
    c.poly([(560, 190), (720, 190), (752, 420), (528, 420)], fill: hex(0xE6E3DC), stroke: hex(0xD8D4CB), lw: 2); c.poly([(566, 250), (500, 206), (478, 176), (492, 170), (524, 200), (572, 216)], fill: hex(0xE0DCD4)); c.poly([(724, 214), (800, 220), (812, 330), (748, 372)], stroke: hex(0xD3CEC4), lw: 14, close: false, smooth: true); c.rect(520, 424, 240, 22, hex(0xD8D4CB), r: 8); c.rect(612, 172, 56, 16, hex(0xD3CEC4), r: 6)
    c.text("dawn & co.", 56, 40, 14, m, f: .avenir, track: 2); c.text("온도를 1도씩 맞추는\n전기 주전자", 56, 120, 32, hex(0x8F8A80), w: .light, f: .neo, lh: 1.4)
    c.text("가늘고 고른 물줄기로 천천히 내립니다.\n끓인 뒤 한 시간 동안 따뜻하게 둡니다.", 56, 228, 15, l, f: .neo, lh: 1.7); c.text("0.8L · 1200W · 무광 흰색", 56, 304, 13, l, f: .neo); c.text("98,000원", 56, 356, 24, m, f: .neo); c.text("자세히 보기  →", 56, 410, 14, m, f: .neo); c.line(56, 434, 142, 434, hex(0xC9C4BA))
}

// MARK: spreadsheets

struct SheetLook { var bg: NSColor, bar: NSColor, head: NSColor, headFg: NSColor, grid: NSColor, fg: NSColor, dim: NSColor, sel: NSColor }
let sheetLight = SheetLook(bg: .white, bar: hex(0xF4F6F8), head: hex(0xF1F3F5), headFg: hex(0x6B7280), grid: hex(0xDFE3E8), fg: ink, dim: sub, sel: hex(0x1A8F4A))
let sheetDark = SheetLook(bg: hex(0x1C1E22), bar: hex(0x26292F), head: hex(0x24272D), headFg: hex(0x9AA1AC), grid: hex(0x363A42), fg: hex(0xE4E7EB), dim: hex(0x9AA1AC), sel: hex(0x4CB782))

func sheet(_ c: Canvas, _ look: SheetLook, title: String, tabs: [String], cell: String, formula: String, cols: [CGFloat], align: [Align], rows: [[String]], bold: Set<Int>, sel: (Int, Int), color: ((Int, Int, String) -> NSColor?)? = nil) {
    c.fill(look.bg); c.rect(0, 0, c.w, 40, look.bar); c.symbol("tablecells.fill", 22, 20, 14, look.sel); c.text(title, 40, 11, 13.5, look.fg, w: .semibold)
    c.rect(0, 40, c.w, 30, look.bg); c.text(cell, 24, 46, 12.5, look.fg); c.line(66, 44, 66, 66, look.grid); c.text("fx", 78, 46, 12.5, look.dim, f: .serif); c.text(formula, 104, 46, 12.5, look.fg); c.line(0, 70, c.w, 70, look.grid)
    let rh: CGFloat = 27, x0: CGFloat = 40, y0: CGFloat = 70; c.rect(0, y0, c.w, 24, look.head); var x = x0
    for (i, cw) in cols.enumerated() { c.text(String(UnicodeScalar(65 + i)!), x + cw / 2, y0 + 3, 12, look.headFg, align: .center); c.line(x, y0, x, y0 + 24 + rh * CGFloat(rows.count), look.grid); x += cw }
    c.line(x, y0, x, y0 + 24 + rh * CGFloat(rows.count), look.grid); c.rect(0, y0 + 24, x0, rh * CGFloat(rows.count), look.head)
    for (r, row) in rows.enumerated() { let y = y0 + 24 + CGFloat(r) * rh; c.line(0, y, x, y, look.grid); c.text("\(r + 1)", x0 / 2, y + 5, 11.5, look.headFg, align: .center); var cx = x0
        for (k, v) in row.enumerated() { if !v.isEmpty { c.text(v, cx + 7, y + 4, 13, color?(r, k, v) ?? look.fg, w: bold.contains(r) ? .semibold : .regular, align: align[k], width: cols[k] - 14, one: true) }; cx += cols[k] } }
    let sx = x0 + cols[0..<sel.1].reduce(0, +), sy = y0 + 24 + CGFloat(sel.0) * rh; c.rect(sx, sy, cols[sel.1], rh, nil, stroke: look.sel, lw: 2)
    let by = c.h - 30; c.rect(0, by, c.w, 30, look.bar); var tx: CGFloat = 40; for (i, t) in tabs.enumerated() { let tw = c.width(t, 12.5) + 28; if i == 0 { c.rect(tx, by, tw, 27, look.bg) }; c.text(t, tx + tw / 2, by + 5, 12.5, i == 0 ? look.sel : look.dim, w: i == 0 ? .semibold : .regular, align: .center); tx += tw + 4 }
}

func sheetBudget(_ c: Canvas) {
    let rows = [["날짜", "분류", "내용", "나간 돈", "들어온 돈", "비고"], ["11/01", "주거", "월세", "650,000", "", "302호"], ["11/03", "식비", "장보기", "36,700", "", "햇살마트"], ["11/07", "교통", "버스·지하철 정기권", "62,000", "", ""], ["11/10", "수입", "급여", "", "2,950,000", "세금 떼고"], ["11/14", "식비", "커피, 빵", "18,300", "", ""], ["11/21", "선물", "하린 생일", "120,000", "", "세린이랑 같이"], ["11/25", "통신", "휴대폰 요금", "45,000", "", "자동 납부"], ["11/28", "취미", "필름 현상", "23,000", "", "2통"], ["", "", "", "", "", ""], ["합계", "", "", "955,000", "2,950,000", ""], ["남은 돈", "", "", "", "1,995,000", ""]]
    sheet(c, sheetLight, title: "2026 가계부", tabs: ["11월", "10월", "9월", "연간 정리"], cell: "D11", formula: "=SUM(D2:D9)", cols: [90, 90, 220, 130, 140, 170], align: [.left, .left, .left, .right, .right, .left], rows: rows, bold: [0, 10, 11], sel: (10, 3)) { r, k, v in r > 0 && k == 3 ? hex(0xC4312B) : (r > 0 && k == 4 ? hex(0x1D5FBF) : nil) }
}

func sheetSales(_ c: Canvas) {
    let rows = [["Region", "Q1", "Q2", "Q3", "Q4", "Total", "vs. 2025"], ["North", "412", "438", "471", "502", "1,823", "+8.1%"], ["South", "365", "351", "340", "322", "1,378", "−4.6%"], ["East", "528", "560", "601", "655", "2,344", "+12.3%"], ["West", "297", "310", "305", "318", "1,230", "+1.2%"], ["Overseas", "144", "189", "236", "291", "860", "+41.0%"], ["Total", "1,746", "1,848", "1,953", "2,088", "7,635", "+7.9%"]]
    sheet(c, sheetLight, title: "Revenue by region 2026 (USD thousand)", tabs: ["Summary", "Raw data", "Targets"], cell: "F7", formula: "=SUM(B7:E7)", cols: [150, 100, 100, 100, 100, 120, 120], align: [.left, .right, .right, .right, .right, .right, .right], rows: rows, bold: [0, 6], sel: (6, 5)) { r, k, v in k == 6 && r > 0 ? (v.hasPrefix("+") ? hex(0x1D8F4E) : hex(0xC4312B)) : nil }
}

func sheetStock(_ c: Canvas) {
    let rows = [["코드", "품목", "보관 위치", "현재 수량", "최소 수량", "상태"], ["A-1003", "무선 마우스", "2층 B열 4칸", "14", "50", "부족"], ["A-1010", "키보드 덮개", "2층 B열 7칸", "230", "80", "정상"], ["B-2207", "노트북 받침대", "1층 A열 1칸", "61", "60", "주의"], ["B-2215", "모니터 팔", "1층 A열 3칸", "0", "20", "없음"], ["C-3001", "HDMI 케이블 2m", "3층 C열 9칸", "412", "150", "정상"], ["C-3012", "멀티탭 6구", "3층 C열 2칸", "38", "40", "부족"], ["D-4100", "책상용 조명", "1층 D열 5칸", "97", "30", "정상"], ["D-4122", "발 받침대", "1층 D열 8칸", "25", "25", "주의"]]
    sheet(c, sheetDark, title: "창고 재고 현황 12월 3주", tabs: ["재고", "입고 예정", "거래처"], cell: "F5", formula: "=IF(D5=0,\"없음\",IF(D5<E5,\"부족\",\"정상\"))", cols: [110, 200, 180, 120, 120, 110], align: [.left, .left, .left, .right, .right, .center], rows: rows, bold: [0], sel: (4, 5)) { r, k, v in k == 5 ? ["부족": hex(0xF2A33A), "없음": hex(0xFF6B68), "정상": hex(0x4CB782), "주의": hex(0xE8D26A)][v] : nil }
}

// MARK: charts

func chartBar(_ c: Canvas) {
    c.fill(.white); let v: [CGFloat] = [42, 55, 48, 63, 71, 66, 82, 90, 77, 69, 58, 95]
    for i in 0...4 { let y = 420 - CGFloat(i) * 92; c.line(56, y, 730, y, hex(0xE6E9EE)); c.text("\(i * 25)", 46, y - 9, 12, hex(0x8A92A0), align: .right) }
    for (i, k) in v.enumerated() { let x = 74 + CGFloat(i) * 55; c.rect(x, 420 - k * 3.68, 34, k * 3.68, hex(0x2F6BFF), r: 3); c.text("\(i + 1)", x + 17, 428, 12, hex(0x8A92A0), align: .center) }
}

func chartLine(_ c: Canvas) {
    c.fill(.white); c.text("Weekly active users", 36, 22, 18, ink, w: .semibold); c.text("Jul 6 – Dec 13, thousands", 36, 50, 13, sub)
    for i in 0...4 { let y = 390 - CGFloat(i) * 72; c.line(70, y, 790, y, hex(0xEEF0F3)); c.text("\(20 + i * 10)", 60, y - 9, 12, hex(0x8A92A0), align: .right) }
    for (i, m) in ["Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].enumerated() { c.text(m, 96 + CGFloat(i) * 130, 400, 12, hex(0x8A92A0), align: .center) }
    var g = Rng(21); var p: [(CGFloat, CGFloat)] = []; for i in 0..<24 { let base = 57 - CGFloat(i) * 1.35 + (i > 14 ? -CGFloat(i - 14) * 0.25 : 0); p.append((80 + CGFloat(i) * 30.6, 390 - (base + g.range(-1.8, 1.8) - 20) * 7.2)) }
    c.poly(p, stroke: hex(0xE0312B), lw: 3, close: false); c.circle(p.last!.0, p.last!.1, 6, hex(0xE0312B))
}

func chartPie(_ c: Canvas) {
    c.fill(hex(0xFBFBFD)); c.text("몇 살이신가요?", 40, 28, 20, ink, w: .bold); c.text("응답 1,204명", 40, 60, 13.5, sub)
    let d: [(String, CGFloat, UInt32)] = [("20대", 34, 0x6C5CE7), ("30대", 29, 0x00B8A9), ("40대", 22, 0xFFB142), ("50대 이상", 15, 0xFF6B81)]; var a = -CGFloat.pi / 2
    for k in d { let b = a + 2 * .pi * k.1 / 100; c.arc(220, 280, 110, a, b, hex(k.2), 62); a = b }
    for (i, k) in d.enumerated() { let y = 204 + CGFloat(i) * 42; c.rect(410, y + 3, 16, 16, hex(k.2), r: 4); c.text(k.0, 436, y, 15, ink); c.text("\(Int(k.1))%", 580, y, 15, ink, w: .bold, align: .right) }
}

func chartScatter(_ c: Canvas) {
    c.fill(.white); c.line(50, 470, 670, 470, hex(0x9AA3AF), 1.5); c.line(50, 470, 50, 30, hex(0x9AA3AF), 1.5); for i in 1...6 { c.line(50 + CGFloat(i) * 100, 470, 50 + CGFloat(i) * 100, 476, hex(0x9AA3AF)); c.line(44, 470 - CGFloat(i) * 70, 50, 470 - CGFloat(i) * 70, hex(0x9AA3AF)) }
    var g = Rng(3); func n() -> CGFloat { (g.next() + g.next() + g.next() + g.next() - 2) }
    for _ in 0..<85 { c.circle(230 + n() * 105, 330 + n() * 80, 5.5, hex(0xF28C28, 0.72)) }; for _ in 0..<75 { c.circle(480 + n() * 100, 170 + n() * 75, 5.5, hex(0x7048C8, 0.7)) }
}

func chartCandle(_ c: Canvas) {
    c.fill(hex(0x11151C)); for i in 0..<7 { let y = 40 + CGFloat(i) * 62; c.line(0, y, 910, y, hex(0x1F2630)); c.text(String(format: "%.2f", 78.5 - Double(i) * 2.5), 984, y - 9, 12, hex(0x8791A1), f: .mono, align: .right) }
    var g = Rng(41), p: CGFloat = 230, ma: [(CGFloat, CGFloat)] = [], hist: [CGFloat] = []
    for i in 0..<56 { let x = 14 + CGFloat(i) * 16; let drift: CGFloat = i < 22 ? 2.6 : (i < 36 ? -4.4 : 3.2); let o = p, cl = min(390, max(60, p + g.range(-16, 16) - drift)); let hi = min(o, cl) - g.range(2, 14), lo = max(o, cl) + g.range(2, 14); let up = cl < o, k = up ? hex(0x26C281) : hex(0xF0475B)
        c.line(x + 5, hi, x + 5, lo, k, 1.2); c.rect(x, min(o, cl), 10, max(2, abs(cl - o)), k); let v = g.range(14, 70); c.rect(x, 540 - v, 10, v, up ? hex(0x26C281, 0.45) : hex(0xF0475B, 0.45)); p = cl; hist.append(cl); let s = hist.suffix(9); ma.append((x + 5, s.reduce(0, +) / CGFloat(s.count))) }
    c.poly(ma, stroke: hex(0xF5C542), lw: 1.8, close: false); c.rect(914, p - 11, 76, 22, hex(0x26C281), r: 3); c.text(String(format: "%.2f", 78.5 - Double(p - 40) / 62 * 2.5), 952, p - 10, 12, hex(0x0B1410), w: .semibold, f: .mono, align: .center)
}
