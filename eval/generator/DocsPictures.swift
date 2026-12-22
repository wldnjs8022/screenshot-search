import AppKit

// MARK: map-like drawings

func mapPark(_ c: Canvas) {
    c.fill(hex(0xF2EFE9)); var g = Rng(17)
    for i in 0..<9 { for k in 0..<7 { let x = 20 + CGFloat(i) * 104, y = 16 + CGFloat(k) * 96; for _ in 0..<4 { let bx = x + g.range(4, 58), by = y + g.range(4, 52); c.rect(bx, by, g.range(14, 32), g.range(12, 28), hex(0xDFDAD0), r: 1) } } }
    c.poly([(330, 150), (560, 120), (640, 210), (610, 370), (430, 400), (320, 300)], fill: hex(0xBFE0AE), smooth: true); for _ in 0..<46 { let x = g.range(352, 600), y = g.range(170, 368); c.circle(x, y, g.range(4, 8), hex(0x93C47D)) }; c.ellipse(430, 230, 96, 58, hex(0x9CCDEB))
    for i in 0..<9 { let x = 10 + CGFloat(i) * 104; if x > 320 && x < 610 { c.line(x, 0, x, 130, .white, 9); c.line(x, 400, x, c.h, .white, 9) } else { c.line(x, 0, x, c.h, .white, 9) } }
    for k in 0..<7 { let y = 8 + CGFloat(k) * 96; if y > 140 && y < 390 { c.line(0, y, 322, y, .white, 9); c.line(640, y, c.w, y, .white, 9) } else { c.line(0, y, c.w, y, .white, 9) } }
    c.poly([(-10, 560), (180, 500), (380, 520), (560, 470), (740, 500), (910, 430)], stroke: hex(0x8FC6E8), lw: 44, close: false, smooth: true); c.poly([(-10, 60), (200, 90), (420, 70), (700, 40), (910, 90)], stroke: hex(0xE9A13B), lw: 15, close: false, smooth: true); c.poly([(-10, 60), (200, 90), (420, 70), (700, 40), (910, 90)], stroke: hex(0xFBD58B), lw: 11, close: false, smooth: true)
    c.line(218, 440, 218, 580, hex(0xFFFFFF), 11); c.line(738, 440, 738, 560, .white, 11)
    c.poly([(218, 570), (218, 392), (330, 392), (426, 330), (540, 250)], stroke: hex(0x3B7DED), lw: 6, close: false); c.circle(218, 570, 11, .white); c.circle(218, 570, 8, hex(0x3B7DED))
    c.ellipse(532, 246, 18, 7, hex(0x000000, 0.25)); c.poly([(541, 250), (520, 214), (522, 194), (541, 182), (560, 194), (562, 214)], fill: hex(0xE33E33), smooth: true); c.circle(541, 206, 8, .white)
    c.rect(c.w - 52, c.h - 100, 36, 72, .white, r: 6, shadow: 6); c.symbol("plus", c.w - 34, c.h - 82, 15, hex(0x5F6368)); c.symbol("minus", c.w - 34, c.h - 46, 15, hex(0x5F6368)); c.line(c.w - 46, c.h - 64, c.w - 22, c.h - 64, rule)
}

func mapTransit(_ c: Canvas) {
    c.fill(hex(0xFAFAF8)); let a = hex(0x2E9E5B), b = hex(0x2F6BD8), o = hex(0xF0802B)
    c.poly([(60, 160), (300, 160), (420, 280), (620, 280), (840, 280)], stroke: a, lw: 11, close: false); c.poly([(160, 560), (160, 420), (300, 280), (420, 280), (560, 140), (840, 140)], stroke: b, lw: 11, close: false); c.poly([(620, 60), (620, 280), (620, 440), (460, 560), (300, 560)], stroke: o, lw: 11, close: false)
    let st: [(CGFloat, CGFloat, String, NSColor, Int, Bool)] = [(60, 160, "솔숲", a, 0, false), (180, 160, "달맞이언덕", a, 0, false), (300, 160, "한울대", a, 0, false), (420, 280, "시계탑", a, 1, true), (520, 280, "은하", a, 0, false), (620, 280, "물빛공원", a, 1, true), (730, 280, "두루", a, 0, false), (840, 280, "새터", a, 0, false),
        (160, 560, "노을항", b, 2, false), (160, 440, "가람", b, 2, false), (250, 330, "옛장터", b, 2, false), (560, 140, "별마루", b, 0, false), (700, 140, "너른들", b, 0, false), (840, 140, "샘골", b, 0, false), (620, 60, "꽃재", o, 2, false), (620, 170, "바람고개", o, 2, false), (620, 400, "도서관", o, 2, false), (460, 560, "나루터", o, 3, false), (300, 560, "종점마을", o, 3, false)]
    for s in st { c.circle(s.0, s.1, s.5 ? 13 : 9, .white, stroke: s.5 ? ink : s.3, lw: s.5 ? 4 : 4); switch s.4 { case 0: c.text(s.2, s.0, s.1 - 34, 14, ink, w: .medium, align: .center); case 1: c.text(s.2, s.0 + 18, s.1 + 12, 15, ink, w: .bold); case 3: c.text(s.2, s.0, s.1 + 16, 14, ink, w: .medium, align: .center); default: c.text(s.2, s.0 + 20, s.1 - 10, 14, ink, w: .medium) } }
    for (i, k) in [("1호선", a), ("2호선", b), ("3호선", o)].enumerated() { let y = 500 + CGFloat(i) * 28; c.line(720, y, 760, y, k.1, 9); c.text(k.0, 772, y - 10, 14, ink) }
}

func planFloor(_ c: Canvas) {
    c.fill(.white); let w = hex(0x2B2F36), t = hex(0x9AA1AC)
    c.rect(60, 60, 640, 460, hex(0xFBFAF6), stroke: w, lw: 10); c.rect(65, 420, 630, 95, hex(0xEEF3F6)); c.line(60, 420, 700, 420, w, 4)
    c.line(300, 60, 300, 270, w, 8); c.line(60, 270, 230, 270, w, 8); c.line(300, 270, 300, 230, w, 8); c.line(470, 60, 470, 240, w, 8); c.line(470, 240, 700, 240, w, 8); c.line(560, 240, 560, 420, w, 8)
    for (x, y, a, b) in [(230, 270, CGFloat(-1.57), CGFloat(0)), (470, 180, 1.57, 3.14), (560, 330, 1.57, 3.14)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.arc(x, y, 54, a, b, t, 1.5) }
    c.rect(86, 90, 110, 130, nil, r: 6, stroke: t); c.rect(94, 98, 42, 26, nil, r: 4, stroke: t); c.rect(144, 98, 42, 26, nil, r: 4, stroke: t); c.rect(590, 90, 84, 110, nil, r: 6, stroke: t); c.rect(90, 330, 150, 56, nil, r: 10, stroke: t); c.rect(140, 300, 0.1, 0.1); c.circle(390, 340, 36, nil, stroke: t); for a in 0..<4 { let k = CGFloat(a) * 1.57 + 0.78; c.circle(390 + cos(k) * 52, 340 + sin(k) * 52, 11, nil, stroke: t) }
    c.rect(316, 76, 140, 30, nil, stroke: t); c.circle(346, 91, 8, nil, stroke: t); c.circle(372, 91, 8, nil, stroke: t); c.rect(400, 80, 40, 22, nil, r: 4, stroke: t); c.rect(640, 262, 40, 60, nil, r: 14, stroke: t); c.rect(580, 262, 30, 24, nil, r: 5, stroke: t)
    for (s, d, x, y) in [("침실 1", "3.4 × 3.0m", 180, 232), ("주방", "2.4 × 3.0m", 385, 140), ("침실 2", "3.2 × 2.6m", 540, 130), ("거실", "4.8 × 3.6m", 300, 390 - 90), ("욕실", "", 626, 360), ("발코니", "7.0 × 1.3m", 380, 446)] as [(String, String, CGFloat, CGFloat)] { if s == "침실 1" { c.text(s, 246, 130, 15, ink, w: .semibold, align: .center); c.text(d, 246, 152, 11.5, sub, align: .center) } else { c.text(s, x, y, 15, ink, w: .semibold, align: .center); if !d.isEmpty { c.text(d, x, y + 22, 11.5, sub, align: .center) } } }
    c.text("현관", 510, 390, 13, ink, w: .medium, align: .center); c.line(60, 40, 700, 40, t); c.line(60, 34, 60, 46, t); c.line(700, 34, 700, 46, t); c.rect(350, 28, 60, 22, .white); c.text("9.6m", 380, 30, 12.5, sub, align: .center)
}

// MARK: illustrations

func illusMountain(_ c: Canvas) {
    c.gradient(0, 0, c.w, 380, [hex(0x3A2A66), hex(0xC8527A), hex(0xFF9A56), hex(0xFFD98A)]); c.circle(560, 288, 58, hex(0xFFF0C2)); c.circle(560, 288, 84, hex(0xFFE9A8, 0.25))
    c.poly([(0, 330), (110, 210), (200, 280), (330, 150), (450, 290), (560, 230), (690, 320), (800, 220), (900, 300), (900, 400), (0, 400)], fill: hex(0x7A4A86)); c.poly([(330, 150), (296, 186), (322, 198), (340, 184), (362, 200), (368, 194)], fill: hex(0xF9E4E0))
    c.poly([(0, 360), (140, 290), (270, 350), (410, 290), (540, 356), (700, 300), (900, 368), (900, 420), (0, 420)], fill: hex(0x4A2E63)); c.gradient(0, 396, c.w, 164, [hex(0xE88B62), hex(0x6A3D74), hex(0x2B1D4A)]); for i in 0..<9 { let y = 406 + CGFloat(i) * 13; c.rect(560 - 46 + CGFloat(i * 2), y, 92 - CGFloat(i * 5), 4, hex(0xFFE9B0, 0.7), r: 2) }
    var g = Rng(6); for i in 0..<30 { let x = CGFloat(i) * 32 + g.range(-8, 8), h = g.range(40, 96); if x > 430 && x < 690 { continue }; c.poly([(x, 430 - h), (x - 13, 430), (x + 13, 430)], fill: hex(0x1E1435)) }; c.poly([(0, 428), (400, 424), (420, 436), (0, 470)], fill: hex(0x1E1435)); c.poly([(900, 428), (720, 424), (700, 436), (900, 470)], fill: hex(0x1E1435))
    for (x, y) in [(220, 110), (246, 98), (276, 116)] as [(CGFloat, CGFloat)] { c.arc(x - 7, y, 8, 3.6, 5.8, hex(0x2B1D4A), 2); c.arc(x + 7, y, 8, 3.6, 5.8, hex(0x2B1D4A), 2) }
}

func illusCat(_ c: Canvas) {
    c.fill(hex(0xCFE6F2)); c.ellipse(120, 420, 400, 90, hex(0x8E6BB8)); c.ellipse(140, 412, 360, 74, hex(0xA988CF)); let o = hex(0xF2994A), d = hex(0xD9782B), k = hex(0x2D2A26)
    c.poly([(440, 420), (520, 400), (540, 330), (500, 290)], stroke: o, lw: 30, close: false, smooth: true); c.ellipse(196, 230, 250, 226, o); c.ellipse(262, 300, 118, 150, hex(0xFFF1E0)); for i in 0..<3 { c.poly([(206 + CGFloat(i) * 6, 300 + CGFloat(i) * 36), (238 + CGFloat(i) * 6, 312 + CGFloat(i) * 34)], stroke: d, lw: 8, close: false); c.poly([(436 - CGFloat(i) * 6, 300 + CGFloat(i) * 36), (404 - CGFloat(i) * 6, 312 + CGFloat(i) * 34)], stroke: d, lw: 8, close: false) }
    c.poly([(212, 160), (206, 60), (290, 104)], fill: o); c.poly([(428, 160), (434, 60), (350, 104)], fill: o); c.poly([(224, 134), (220, 84), (264, 108)], fill: hex(0xF7B7B2)); c.poly([(416, 134), (420, 84), (376, 108)], fill: hex(0xF7B7B2)); c.ellipse(200, 86, 240, 200, o)
    for x in [296, 320, 344] as [CGFloat] { c.poly([(x, 92), (x, 126)], stroke: d, lw: 8, close: false) }; c.circle(272, 182, 21, .white); c.circle(368, 182, 21, .white); c.circle(274, 184, 14, hex(0x4C9A5B)); c.circle(366, 184, 14, hex(0x4C9A5B)); c.ellipse(270, 172, 8, 24, k); c.ellipse(362, 172, 8, 24, k)
    c.ellipse(284, 206, 72, 52, hex(0xFFF1E0)); c.poly([(310, 214), (330, 214), (320, 226)], fill: hex(0xE8788A)); c.arc(310, 228, 11, 0.2, 2.6, k, 2.5); c.arc(330, 228, 11, 0.5, 2.9, k, 2.5)
    for (y1, y2) in [(218, 208), (228, 228), (238, 250)] as [(CGFloat, CGFloat)] { c.line(276, y1, 190, y2, k, 1.6); c.line(364, y1, 450, y2, k, 1.6) }; c.ellipse(248, 430, 62, 30, hex(0xFFF1E0)); c.ellipse(332, 430, 62, 30, hex(0xFFF1E0))
}

func videoSub(_ c: Canvas) {
    c.gradient(0, 0, c.w, 320, [hex(0x060A18), hex(0x142446), hex(0x28406B)]); var g = Rng(13); for _ in 0..<70 { c.circle(g.range(0, 960), g.range(0, 260), g.range(0.6, 1.6), hex(0xFFFFFF, 0.75)) }; c.circle(700, 96, 38, hex(0xF5EFD2)); c.circle(690, 88, 7, hex(0xE0D8B4)); c.circle(712, 106, 5, hex(0xE0D8B4))
    c.gradient(0, 318, c.w, 222, [hex(0x1B3358), hex(0x070D1C)]); for i in 0..<16 { let y = 326 + CGFloat(i) * 9; c.rect(700 - g.range(14, 50) - CGFloat(i) * 2, y, g.range(40, 90), 2.4, hex(0xF5EFD2, 0.5), r: 1) }
    c.poly([(0, 540), (0, 430), (140, 440), (260, 470), (420, 540)], fill: hex(0x0B0F18), smooth: false); c.circle(168, 388, 13, hex(0x0B0F18)); c.poly([(150, 446), (154, 406), (168, 398), (184, 408), (190, 450)], fill: hex(0x0B0F18))
    c.rect(270, 432, 420, 40, hex(0x000000, 0.45), r: 4); c.text("그날 이후로 나는 바다에 가지 않았다", 480, 438, 22, .white, w: .semibold, align: .center)
    c.symbol("pause.fill", 30, 516, 15, .white); c.symbol("gobackward.10", 64, 516, 15, .white); c.text("24:17", 90, 507, 12.5, .white); c.rect(136, 514, 700, 4, hex(0xFFFFFF, 0.3), r: 2); c.rect(136, 514, 326, 4, hex(0xE4413A), r: 2); c.circle(462, 516, 6, hex(0xE4413A)); c.text("52:08", 850, 507, 12.5, .white); c.symbol("arrow.up.left.and.arrow.down.right", 924, 516, 13, .white)
}

// MARK: everything else

func wifiNote(_ c: Canvas) {
    c.fill(hex(0xC89F6B)); var g = Rng(2); for _ in 0..<900 { c.circle(g.range(0, 440), g.range(0, 420), g.range(0.6, 1.8), hex(0x9C7443, 0.5)) }
    c.ctx.saveGState(); c.ctx.translateBy(x: 220, y: 210); c.ctx.rotate(by: -0.045); c.ctx.translateBy(x: -220, y: -210)
    c.rect(60, 60, 320, 300, hex(0xFFE873), shadow: 14); c.text("2층 와이파이", 90, 90, 26, hex(0x2B2B5A), w: .bold, f: .hand); c.line(90, 134, 270, 134, hex(0x2B2B5A), 2)
    c.text("이름   moonbean_5G", 90, 156, 21, hex(0x2B2B5A), f: .hand); c.text("비번   latte7788!", 90, 204, 21, hex(0x2B2B5A), f: .hand); c.text("안 되면 공유기 껐다 켜기", 90, 284, 17, hex(0xB3341F), f: .hand); c.ctx.restoreGState()
    c.circle(224, 70, 12, hex(0xD43D3D)); c.circle(220, 66, 4, hex(0xFFFFFF, 0.6))
}

func jobAd(_ c: Canvas) {
    c.fill(.white); c.rect(0, 0, c.w, 8, hex(0x2F855A)); c.rect(48, 40, 54, 54, hex(0x2F855A), r: 12); c.symbol("leaf.fill", 75, 67, 24, .white); c.text("솔방울랩", 116, 42, 16, ink, w: .bold); c.text("서울 성동구 · 직원 48명", 116, 68, 13, sub)
    c.text("백엔드 개발자를 찾습니다", 48, 114, 30, ink, w: .bold); var x: CGFloat = 48; for t in ["정규직", "경력 3년 이상", "주 2일 재택"] { let w = c.width(t, 13, w: .medium) + 24; c.button(t, x, 166, w, 28, hex(0xE8F5EE), hex(0x276749), r: 14); x += w + 8 }
    var y: CGFloat = 214
    for (h, l) in [("하는 일", ["결제와 정산을 맡는 서버를 설계하고 운영합니다.", "장애가 났을 때 원인을 찾고 같은 일이 되풀이되지 않게 고칩니다."]), ("이런 분이면 좋겠어요", ["서버 개발 경력이 3년 이상인 분", "관계형 데이터베이스를 깊게 다뤄 본 분", "모르는 것을 모른다고 말할 수 있는 분"]), ("조건", ["연봉 5,500만 ~ 8,000만 원, 스톡옵션은 따로 협의", "점심 식대, 장비 구입비 해마다 200만 원", "서류 마감 2027년 1월 8일 (금)"])] { c.text(h, 48, y, 17, hex(0x2F855A), w: .bold); y += 32; for s in l { c.circle(54, y + 11, 2.5, ink); y = c.text(s, 68, y, 15, ink) + 6 }; y += 14 }
    c.button("지원하기", 48, y + 4, 180, 48, hex(0x2F855A), .white, r: 10, size: 16, w: .bold); c.button("나중에 보기", 240, y + 4, 130, 48, .white, ink, r: 10, size: 15, stroke: rule)
}

func clinic(_ c: Canvas) {
    c.fill(.white); c.rect(0, 0, c.w, 60, hex(0xF7F7F8)); c.symbol("chevron.left", 22, 30, 17, hex(0x0A6CFF), w: .semibold); c.text("02-000-7719", c.w / 2, 19, 16, ink, w: .semibold, align: .center); c.line(0, 60, c.w, 60, rule); c.text("12월 22일 화요일 오전 9:05", c.w / 2, 78, 11.5, sub, align: .center)
    let t = "[늘푸른내과의원]\n김도윤 님, 12월 29일 (화) 오전 10시 20분에 위내시경이 잡혀 있습니다.\n\n- 전날 밤 9시부터 물을 포함해 아무것도 드시지 마세요.\n- 드시는 약이 있으면 미리 알려 주세요.\n- 끝난 뒤에는 어지러울 수 있으니 직접 운전하지 마세요.\n시간을 바꾸시려면 이 번호로 전화 주세요."
    c.rect(16, 106, 330, 268, hex(0xE9E9EB), r: 18); c.text(t, 32, 118, 15, ink, width: 298, lh: 1.45, wrap: .char)
    c.rect(16, c.h - 46, c.w - 32, 34, .white, r: 17, stroke: hex(0xD0D2D7)); c.text("문자 메시지", 32, c.h - 39, 13.5, hex(0xA0A4AB))
}

func healthResult(_ c: Canvas) {
    c.fill(.white); c.text("건강검진 결과표", 40, 28, 24, ink, w: .bold, f: .neo); c.text("김도윤 · 2026년 11월 6일 · 늘푸른내과의원", 40, 66, 13.5, sub, f: .neo)
    let rows = [["항목", "결과", "정상 범위", "판정"], ["혈압", "118 / 76 mmHg", "120 / 80 미만", "정상"], ["공복 혈당", "104 mg/dL", "100 미만", "주의"], ["총콜레스테롤", "212 mg/dL", "200 미만", "주의"], ["중성지방", "131 mg/dL", "150 미만", "정상"], ["간 수치 (ALT)", "22 U/L", "35 이하", "정상"], ["체질량지수", "23.4 kg/m²", "18.5 – 24.9", "정상"], ["요단백", "음성", "음성", "정상"], ["시력 (왼쪽 / 오른쪽)", "0.8 / 1.0", "0.5 이상", "정상"]]
    c.table(40, 100, [220, 190, 190, 140], rows, rowH: 38, size: 14.5, fg: ink, head: hex(0x3E5C76), headBg: hex(0xEAF1F6), grid: hex(0xDCE3EA), align: [.left, .left, .left, .center], f: .neo) { r, k, v in k == 3 && r > 0 ? (v == "주의" ? hex(0xD9701A) : hex(0x1D8F4E)) : (r > 0 && k == 1 && (r == 2 || r == 3) ? hex(0xD9701A) : nil) }
    c.rect(40, 460, 740, 84, hex(0xFFF6EC), r: 8); c.text("의사 소견", 60, 472, 14, hex(0xB45309), w: .bold, f: .neo); c.text("공복 혈당이 경계에 있습니다. 단 음료를 줄이고 하루 30분 걷기를 권합니다. 석 달 뒤 다시 재 보시기 바랍니다.", 60, 496, 14, ink, f: .neo, width: 700)
}

func weather(_ c: Canvas) {
    c.gradient(0, 0, c.w, c.h, [hex(0x3F87D6), hex(0x8CC3EE)]); _ = c.phoneBar("2:52", .white); let w = NSColor.white, f = hex(0xFFFFFF, 0.8)
    c.text("마포구", c.w / 2, 70, 26, w, w: .medium, align: .center); c.text("-3°", c.w / 2 + 8, 104, 76, w, w: .thin, align: .center, lh: 1.2); c.text("맑음 · 체감 온도 -8°", c.w / 2, 200, 17, w, align: .center); c.text("최고 2°  최저 -7°", c.w / 2, 226, 16, w, align: .center)
    c.rect(16, 268, c.w - 32, 124, hex(0x2A6DB8, 0.45), r: 14); for (i, h) in [("지금", "☀️", "-3°"), ("16시", "☀️", "-3°"), ("17시", "🌤️", "-4°"), ("18시", "🌙", "-5°"), ("19시", "🌙", "-6°"), ("20시", "☁️", "-6°")].enumerated() { let x = 50 + CGFloat(i) * 62; c.text(h.0, x, 282, 14, f, align: .center); c.text(h.1, x, 308, 22, w, align: .center); c.text(h.2, x + 3, 350, 16, w, w: .medium, align: .center) }
    c.rect(16, 406, c.w - 32, 60, hex(0x2A6DB8, 0.45), r: 14); c.text("금요일 오전에 눈이 3cm쯤 쌓이겠습니다", 34, 426, 14.5, w)
    c.rect(16, 480, c.w - 32, 206, hex(0x2A6DB8, 0.45), r: 14); for (i, d) in [("수", "☀️", "-8°", "1°"), ("목", "☁️", "-5°", "3°"), ("금", "🌨️", "-4°", "0°"), ("토", "☀️", "-9°", "-1°"), ("일", "🌤️", "-6°", "2°")].enumerated() { let y = 490 + CGFloat(i) * 38; c.text(d.0, 36, y + 5, 16, w, w: .medium); c.text(d.1, 92, y + 1, 20, w, align: .center); c.text(d.2, 180, y + 5, 16, f, align: .right); c.rect(196, y + 14, 130, 5, hex(0xFFFFFF, 0.25), r: 2.5); c.rect(206 + CGFloat(i * 9), y + 14, 70, 5, hex(0xBEE3FF), r: 2.5); c.text(d.3, c.w - 36, y + 5, 16, w, align: .right) }
}

func qrTicket(_ c: Canvas) {
    c.fill(hex(0x2A1E3F)); c.rect(24, 24, c.w - 48, c.h - 48, .white, r: 18); c.gradient(24, 24, c.w - 48, 150, [hex(0x7D3CCF), hex(0xF26A8D), hex(0xFFC46B)], r: 18, horizontal: true); c.rect(24, 150, c.w - 48, 26, .white); var g = Rng(19); for _ in 0..<26 { c.circle(g.range(40, 360), g.range(40, 146), g.range(3, 15), hex(0xFFFFFF, 0.28)) }
    c.text("빛의 정원", c.w / 2, 166, 25, ink, w: .bold, align: .center); c.text("하늘시립미술관 지하 1층", c.w / 2, 204, 14, sub, align: .center); c.qr(c.w / 2 - 88, 244, 176, ink, seed: 77); c.text("BJ-0071-4482", c.w / 2, 428, 13, sub, f: .mono, align: .center); c.line(44, 464, c.w - 44, 464, hex(0xCBD0D8), 1.5, dash: [6, 5])
    var y = pair(c, "날짜", "2027년 1월 3일 (일)", 480, 48, c.w - 48, 15, sub, ink, wb: .semibold); y = pair(c, "들어가는 시각", "오후 2시", y, 48, c.w - 48, 15, sub, ink, wb: .semibold); y = pair(c, "인원", "어른 2명", y, 48, c.w - 48, 15, sub, ink, wb: .semibold); c.text("입구에서 이 화면을 보여 주세요", c.w / 2, y + 12, 13, hex(0x7D3CCF), w: .medium, align: .center)
}

func emailInbox(_ c: Canvas) {
    c.fill(.white); c.rect(0, 0, 190, c.h, hex(0xF1F2F5)); c.lights(20, 22); for (i, k) in [("받은 편지", "tray.fill", "12"), ("별표", "star", ""), ("보낸 편지", "paperplane", ""), ("임시 보관", "doc", "2"), ("휴지통", "trash", "")].enumerated() { let y = 52 + CGFloat(i) * 34; if i == 0 { c.rect(8, y, 174, 30, hex(0xD9E4FB), r: 7) }; c.symbol(k.1, 28, y + 15, 12, i == 0 ? hex(0x1F5FD6) : sub); c.text(k.0, 46, y + 5, 13.5, i == 0 ? hex(0x1F5FD6) : ink); if !k.2.isEmpty { c.text(k.2, 172, y + 6, 12, sub, align: .right) } }
    c.line(190, 0, 190, c.h, rule); c.line(560, 0, 560, c.h, rule)
    let m: [(String, String, String, String, Bool)] = [("솔방울랩 인사팀", "1차 면접 일정을 알려 드립니다", "서류 합격을 축하드립니다. 화상으로…", "오전 10:12", true), ("구름창고", "12월 이용 요금이 결제되었습니다", "팀 플랜 5명, 60,000원", "오전 9:00", false), ("Harbor Lantern Inn", "Your stay is booked", "Confirmation HLI-55102", "어제", true), ("강하린", "청첩장 보낸다 💌", "토요일 1시야. 밥 꼭 먹고 가!", "어제", false), ("shop-web CI", "Build failed on main", "2 of 148 tests did not pass", "12월 20일", false), ("모퉁이커피", "겨울 한정 메뉴가 나왔어요", "유자 라떼와 밤 스콘을 만나 보세요", "12월 19일", false), ("하늘구립도서관", "반납일이 사흘 남았습니다", "「느린 도시 산책」 외 1권", "12월 18일", false), ("온담서점", "주문하신 책이 출발했습니다", "운송장 번호 6821-0000-5120", "12월 17일", false)]
    for (i, k) in m.enumerated() { let y = 10 + CGFloat(i) * 80; if i == 0 { c.rect(198, y, 354, 76, hex(0x2F6BFF), r: 8) }; let a = i == 0 ? NSColor.white : ink, b = i == 0 ? hex(0xDDE7FF) : sub; if k.4 && i > 0 { c.circle(207, y + 19, 4, hex(0x2F6BFF)) }; c.text(k.0, 216, y + 8, 14, a, w: .bold); c.text(k.3, 540, y + 10, 11.5, b, align: .right); c.text(k.1, 216, y + 29, 13.5, a, width: 324, one: true); c.text(k.2, 216, y + 50, 12.5, b, width: 324, one: true); if i > 0 { c.line(216, y + 78, 552, y + 78, rule) } }
    c.text("1차 면접 일정을 알려 드립니다", 590, 26, 21, ink, w: .bold); c.avatar(608, 82, 18, hex(0x2F855A)); c.text("솔방울랩 인사팀", 636, 64, 13.5, ink, w: .semibold); c.text("받는 사람: 김도윤", 636, 84, 12, sub); c.text("12월 22일 오전 10:12", c.w - 30, 66, 12, sub, align: .right); c.line(590, 116, c.w - 30, 116, rule)
    _ = c.text("김도윤 님, 안녕하세요. 솔방울랩 인사팀입니다.\n\n서류 합격을 축하드립니다. 1차 면접은 아래와 같이 화상으로 진행합니다.\n\n일시   2026년 12월 30일 (수) 오후 2시\n시간   60분 안팎, 실무진 두 명과 이야기합니다\n준비   최근에 맡은 일 하나를 10분 안에 소개해 주세요\n\n접속 주소는 하루 전에 따로 보내 드리겠습니다. 시간이 맞지 않으면 이 편지에 답장해 주세요.\n\n고맙습니다.", 590, 134, 14.5, ink, width: c.w - 620, lh: 1.6)
    c.button("답장", 590, c.h - 62, 84, 34, hex(0x2F6BFF), .white, r: 8); c.button("전달", 684, c.h - 62, 84, 34, .white, ink, r: 8, stroke: rule)
}

func desktopFull(_ c: Canvas) {
    c.gradient(0, 0, c.w, c.h, [hex(0x2D5F8B), hex(0x7FA6A8), hex(0xE3B98C)]); c.poly([(0, 760), (260, 560), (480, 700), (760, 500), (1080, 720), (1320, 590), (1512, 700), (1512, 982), (0, 982)], fill: hex(0x24495F)); c.poly([(0, 860), (340, 720), (700, 840), (1100, 730), (1512, 850), (1512, 982), (0, 982)], fill: hex(0x18313F))
    c.rect(0, 0, c.w, 26, hex(0xF4F4F6, 0.82)); var x: CGFloat = 20; for (i, t) in ["누리", "파일", "편집", "보기", "방문 기록", "창", "도움말"].enumerated() { c.text(t, x, 4, 13, ink, w: i == 0 ? .bold : .regular); x += c.width(t, 13, w: i == 0 ? .bold : .regular) + 20 }; c.symbol("wifi", c.w - 214, 13, 12, ink); c.symbol("battery.75percent", c.w - 186, 13, 14, ink); c.text("12월 22일 (화) 오후 3:41", c.w - 14, 4, 13, ink, align: .right)
    let y0 = c.window(50, 56, 900, 700, "", dark: false, bar: hex(0xE4E7EC)); c.rect(280, 63, 440, 25, .white, r: 7); c.text("wiki.solbangul.example/onboarding", 500, 66, 12.5, sub, align: .center); c.clip(50, 56, 900, 700, r: 10) { c.rect(50.5, y0 + 1, 210, 661, hex(0xF6F7F9)) }; c.text("사내 위키", 70, y0 + 18, 15, ink, w: .bold)
    for (i, t) in ["신규 입사자 안내", "휴가와 근태", "경비 정산", "개발 환경 갖추기", "장애 대응 절차", "회의실 쓰는 법", "디자인 자료"].enumerated() { let y = y0 + 54 + CGFloat(i) * 32; if i == 0 { c.rect(60, y - 4, 190, 28, hex(0xDCE8FD), r: 6) }; c.text(t, 74, y, 13.5, i == 0 ? hex(0x1F5FD6) : hex(0x3C4046)) }
    c.text("신규 입사자 안내", 290, y0 + 24, 27, ink, w: .bold); c.text("마지막 수정 12월 10일, 총무팀", 290, y0 + 66, 12.5, sub); var y = y0 + 98
    c.text("첫날 할 일", 290, y, 18, ink, w: .bold); y += 34; for (i, t) in ["3층 총무팀에서 노트북과 출입증을 받습니다.", "사내 메신저와 VPN 계정을 만듭니다. 임시 비밀번호는 문자로 갑니다.", "보안 교육 영상을 봅니다. 40분쯤 걸립니다.", "점심은 팀에서 함께 먹습니다."].enumerated() { c.text("\(i + 1).", 292, y, 14.5, sub); y = c.text(t, 316, y, 14.5, ink, width: 600) + 8 }
    y += 14; c.text("자주 묻는 것", 290, y, 18, ink, w: .bold); y += 34; for (q, a) in [("연차는 어디서 내나요?", "인사 시스템의 근태 메뉴에서 냅니다. 첫해에는 한 달에 하루씩 생깁니다."), ("법인카드는 언제 나오나요?", "들어온 날부터 2주 뒤에 총무팀에서 나눠 드립니다."), ("의자를 바꿀 수 있나요?", "장비 구입비 안에서 직접 고르시면 됩니다.")] { c.text(q, 292, y, 14.5, ink, w: .semibold); y = c.text(a, 292, y + 23, 14, hex(0x4B5563), width: 620) + 12 }
    let t0 = c.window(890, 470, 580, 330, "shop-web — npm run dev", dark: true, bg: hex(0x16181D)); var ty = t0 + 10; for (s, k) in [("$ npm run dev", hex(0xE6E8EB)), ("  ready in 412 ms", hex(0x7EC16E)), ("  Local:   http://localhost:5173/", hex(0x5CC8E8)), ("  Network: use --host to expose", hex(0x8A919C)), ("15:38:20 [hmr] updated /src/cart/Total.tsx", hex(0xE6E8EB)), ("15:39:02 [hmr] updated /src/cart/Coupon.tsx", hex(0xE6E8EB)), ("15:40:47 warning: unused variable 'discount'", hex(0xF4D03F))] { ty = c.spans([(s, k)], 906, ty, 13, f: .menlo, lh: 1.65) }
    c.rect(1000, 66, 470, 340, hex(0xFFF7D6), r: 10, shadow: 24); c.lights(1018, 85); c.text("오늘 할 일", 1022, 106, 19, ink, w: .bold); for (i, t) in ["경비 정산 올리기 (택시 2건)", "4시 회의실 예약, 6명", "쿠폰 버그 재현하고 이슈로 남기기", "우체국 들르기", "헬스장 등록 알아보기"].enumerated() { let yy = 148 + CGFloat(i) * 38; let done = i == 0; c.rect(1024, yy + 2, 17, 17, done ? hex(0xE0A030) : nil, r: 4, stroke: hex(0xC9A54A), lw: 1.5); if done { c.symbol("checkmark", 1032.5, yy + 10.5, 10, .white, w: .bold) }; c.text(t, 1052, yy, 15, done ? hex(0xA59A78) : ink, strike: done) }
    let dw: CGFloat = 560; c.rect((c.w - dw) / 2, c.h - 82, dw, 66, hex(0xFFFFFF, 0.32), r: 18); for (i, k) in [("folder.fill", 0x3D9BE9), ("safari.fill", 0x2F7DE0), ("envelope.fill", 0x4AA3F0), ("calendar", 0xE0486B), ("note.text", 0xE8B339), ("terminal.fill", 0x2B2F36), ("music.note", 0xE0486B), ("gearshape.fill", 0x7D828C), ("trash.fill", 0x9AA1AC)].enumerated() { if k.0 == "safari.fill" { continue }; let dx = (c.w - dw) / 2 + 12 + CGFloat(i) * 60; c.rect(dx, c.h - 74, 50, 50, hex(UInt32(k.1)), r: 12); c.symbol(k.0, dx + 25, c.h - 49, 22, .white) }
    c.rect((c.w - dw) / 2 + 72, c.h - 74, 50, 50, hex(0x2F9E8F), r: 12); c.symbol("globe", (c.w - dw) / 2 + 97, c.h - 49, 24, .white)
}
