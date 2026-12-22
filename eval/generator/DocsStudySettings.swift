import AppKit

// MARK: slides

func slideOS(_ c: Canvas) {
    c.fill(.white); c.rect(0, 0, 14, c.h, hex(0x1D5D9B)); c.text("교착 상태 (Deadlock)", 52, 34, 36, hex(0x1D3557), w: .bold, f: .neo); c.text("아래 네 조건이 한꺼번에 성립하면 일어난다", 52, 92, 17, sub, f: .neo)
    var y: CGFloat = 146
    for (i, k) in [("상호 배제", "자원은 한 번에 한 프로세스만 쓴다"), ("점유와 대기", "하나를 쥔 채 다른 하나를 기다린다"), ("비선점", "남이 쥔 자원을 빼앗을 수 없다"), ("순환 대기", "기다림이 고리 모양으로 이어진다")].enumerated() {
        c.circle(70, y + 16, 16, hex(0x1D5D9B)); c.text("\(i + 1)", 70, y + 4, 16, .white, w: .bold, align: .center); c.text(k.0, 100, y - 3, 20, ink, w: .bold, f: .neo); c.text(k.1, 100, y + 26, 15, sub, f: .neo); y += 78
    }
    let b = hex(0x1D5D9B), o = hex(0xE07A3F)
    c.circle(640, 200, 38, hex(0xE3EEF8), stroke: b, lw: 2); c.circle(840, 390, 38, hex(0xE3EEF8), stroke: b, lw: 2); c.rect(806, 166, 68, 68, hex(0xFCEBDF), r: 6, stroke: o, lw: 2); c.rect(606, 356, 68, 68, hex(0xFCEBDF), r: 6, stroke: o, lw: 2)
    for (t, x, yy, k) in [("P1", CGFloat(640), CGFloat(200), b), ("R1", 840, 200, o), ("P2", 840, 390, b), ("R2", 640, 390, o)] { c.text(t, x, yy - 13, 18, k, w: .bold, align: .center) }
    c.arrow(682, 200, 800, 200, ink, 2, head: 10); c.arrow(840, 238, 840, 346, ink, 2, head: 10); c.arrow(798, 390, 680, 390, ink, 2, head: 10); c.arrow(640, 352, 640, 244, ink, 2, head: 10)
    c.text("운영체제 7주차", 52, 502, 12, hex(0xA0A6AE), f: .neo); c.text("12 / 38", c.w - 36, 502, 12, hex(0xA0A6AE), f: .neo, align: .right)
}

func slideBio(_ c: Canvas) {
    c.fill(hex(0xF4FAF1)); c.text("Photosynthesis", 48, 36, 40, hex(0x22543D), w: .bold, f: .avenir); c.rect(48, 96, 90, 4, hex(0x6BBF59))
    var y: CGFloat = 124
    for (h, b) in [("Light reactions", "Happen in the thylakoid membrane. Water is split, oxygen is released, and ATP is made."), ("Calvin cycle", "Happens in the stroma. Carbon dioxide is fixed into sugar using that ATP."), ("What limits the rate", "Light intensity, temperature and the amount of CO₂.")] { c.text(h, 48, y, 21, hex(0x2F855A), w: .bold, f: .avenir); y = c.text(b, 48, y + 30, 16, ink, f: .avenir, width: 500) + 14 }
    c.rect(48, 434, 560, 54, .white, r: 8, stroke: hex(0xBFE3B4)); c.text("6 CO₂ + 6 H₂O  →  C₆H₁₂O₆ + 6 O₂", 328, 446, 21, hex(0x22543D), w: .bold, f: .avenir, align: .center)
    c.circle(850, 96, 40, hex(0xFFD54A)); for i in 0..<10 { let a = CGFloat(i) * 0.628; c.line(850 + cos(a) * 50, 96 + sin(a) * 50, 850 + cos(a) * 66, 96 + sin(a) * 66, hex(0xFFC21A), 4) }
    c.poly([(654, 424), (652, 326), (712, 244), (846, 214), (848, 300), (790, 380), (654, 424)], fill: hex(0x6BBF59), stroke: hex(0x3E8E41), lw: 3, smooth: true); c.poly([(640, 440), (720, 340), (836, 226)], stroke: hex(0x2F7D32), lw: 4, close: false, smooth: true)
    for (a, b, d, e) in [(700, 366, 700, 312), (742, 320, 750, 262), (690, 376, 756, 388), (736, 326, 808, 338), (786, 276, 830, 290)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.line(a, b, d, e, hex(0x2F7D32), 2) }
    c.text("Biology 101 · Week 9", 48, 504, 12, hex(0x8AA596), f: .avenir)
}

func slideEcon(_ c: Canvas) {
    c.fill(hex(0x1B1F3B)); c.text("수요와 공급", 48, 34, 36, .white, w: .heavy); c.text("시장 가격은 두 곡선이 만나는 곳에서 정해진다", 48, 90, 16, hex(0xA9B0D6))
    c.arrow(90, 470, 90, 140, .white, 2, head: 10); c.arrow(90, 470, 470, 470, .white, 2, head: 10); c.text("가격", 90, 116, 14, .white, align: .center); c.text("수량", 494, 459, 14, .white, align: .center)
    c.poly([(120, 180), (220, 270), (320, 350), (430, 430)], stroke: hex(0x5CC8FF), lw: 4, close: false, smooth: true); c.poly([(120, 440), (220, 360), (320, 270), (430, 170)], stroke: hex(0xFF7E67), lw: 4, close: false, smooth: true)
    c.text("수요", 446, 420, 16, hex(0x5CC8FF), w: .bold); c.text("공급", 446, 152, 16, hex(0xFF7E67), w: .bold); c.circle(267, 311, 8, hex(0xFFE27A)); c.line(267, 320, 267, 470, hex(0xFFE27A), 1.5, dash: [5, 4]); c.line(90, 311, 258, 311, hex(0xFFE27A), 1.5, dash: [5, 4]); c.text("균형점", 288, 300, 15, hex(0xFFE27A), w: .bold)
    var y: CGFloat = 160
    for (h, b) in [("값이 균형보다 낮으면", "사려는 사람이 많아 물건이 모자란다. 이를 초과 수요라고 한다."), ("값이 균형보다 높으면", "팔리지 않은 물건이 쌓인다. 이를 초과 공급이라고 한다."), ("소득이 늘면", "수요 곡선이 오른쪽으로 옮겨 간다.")] { c.text(h, 560, y, 19, .white, w: .bold); y = c.text(b, 560, y + 28, 15.5, hex(0xC5CAE6), width: 350, lh: 1.5) + 20 }
    c.text("경제학원론 3장", 48, 504, 12, hex(0x6C74A6))
}

func slideML(_ c: Canvas) {
    c.fill(hex(0x0F1117)); c.text("Gradient Descent", 48, 36, 38, .white, w: .bold, f: .round); c.text("θ ← θ − η ∇L(θ)", 48, 98, 26, hex(0x8CE99A), f: .mono)
    var y: CGFloat = 164
    for (h, b) in [("Step too small", "Training crawls and may stop early."), ("Step too large", "The loss bounces around or explodes."), ("What people do", "Warm up for a few hundred steps, then decay.")] { c.rect(48, y + 4, 4, 48, hex(0x7C5CFF)); c.text(h, 66, y, 19, .white, w: .semibold, f: .round); c.text(b, 66, y + 28, 15.5, hex(0xA7AEC0), f: .round); y += 82 }
    var p: [(CGFloat, CGFloat)] = []; for i in 0...40 { let t = CGFloat(i) / 20 - 1; p.append((720 + t * 190, 430 - (1 - t * t) * 0 - 270 * t * t)) }
    c.poly(p, stroke: hex(0x4B5263), lw: 4, close: false); var last: (CGFloat, CGFloat)?
    for t in [-0.92, -0.62, -0.38, -0.2, -0.08, 0.0] as [CGFloat] { let q = (720 + t * 190, 430 - 270 * t * t); if let l = last { c.line(l.0, l.1, q.0, q.1, hex(0xFFB454), 2, dash: [5, 4]) }; c.circle(q.0, q.1, 8, hex(0xFFB454)); last = q }
    c.text("loss", 508, 170, 14, hex(0x7D8597), f: .round); c.text("minimum", 720, 446, 14, hex(0x8CE99A), f: .round, align: .center); c.text("Intro to Machine Learning, week 3", 48, 504, 12, hex(0x596072), f: .round)
}

func slideHistory(_ c: Canvas) {
    c.fill(hex(0xF3E9D2)); c.rect(24, 24, c.w - 48, c.h - 48, nil, stroke: hex(0xB59A6A), lw: 2); c.text("조선 후기 상업의 발달", 60, 52, 34, hex(0x4A2F14), f: .myungjo); c.line(60, 108, 900, 108, hex(0xB59A6A), 1)
    var y: CGFloat = 132
    for t in ["대동법이 실시된 뒤 나라에 물건을 대는 공인이 성장하였다.", "상평통보가 전국에서 쓰이면서 세금도 동전으로 내기 시작하였다.", "보부상이 장시를 돌며 생활에 필요한 물건을 팔았다.", "송상, 만상, 내상처럼 지역에 뿌리를 둔 큰 상인이 활약하였다."] { c.text("○", 60, y, 17, hex(0x8C6A34), f: .myungjo); y = c.text(t, 88, y, 19, hex(0x3A2A18), f: .myungjo, width: 560, lh: 1.6) + 18 }
    c.circle(780, 270, 92, hex(0x9C7A3C)); c.circle(780, 270, 82, hex(0xB89350)); c.rect(756, 246, 48, 48, hex(0xF3E9D2), stroke: hex(0x7A5C28), lw: 4)
    for (t, x, yy) in [("常", CGFloat(780), CGFloat(200)), ("平", 780, 302), ("通", 832, 252), ("寶", 728, 252)] { c.text(t, x, yy, 24, hex(0x4A2F14), f: .myungjo, align: .center) }
    c.text("그림. 숙종 때부터 널리 쓰인 동전", 780, 376, 13, hex(0x7A6240), f: .myungjo, align: .center); c.text("한국사 24", 60, 484, 12, hex(0x9A8560), f: .myungjo)
}

// MARK: calendars

func calMonth(_ c: Canvas) {
    c.fill(.white); c.text("2026년 12월", 28, 22, 26, ink, w: .bold); c.button("오늘", c.w - 170, 24, 56, 30, hex(0xF1F2F4), ink, r: 7); c.symbol("chevron.left", c.w - 88, 39, 14, sub); c.symbol("chevron.right", c.w - 50, 39, 14, sub)
    let cw = (c.w - 40) / 7, top: CGFloat = 78
    for (i, d) in ["일", "월", "화", "수", "목", "금", "토"].enumerated() { c.text(d, 20 + cw * CGFloat(i) + cw / 2, top, 12.5, i == 0 ? hex(0xD6453D) : (i == 6 ? hex(0x2F6BFF) : sub), w: .medium, align: .center) }
    let ev: [Int: [(String, UInt32)]] = [1: [("월세 이체", 0x7C8794)], 4: [("치과 15:00", 0x2EB67D)], 7: [("분리수거 당번", 0x7C8794)], 11: [("팀 송년회 18:30", 0xE05299)], 15: [("카드값 빠짐", 0x7C8794)], 18: [("동기 모임 19:30", 0xF08A24)], 19: [("하린 결혼식 13:00", 0xE05299)], 23: [("반품 수거", 0x7C8794)], 24: [("속초 여행", 0x2F6BFF)], 25: [("속초 여행", 0x2F6BFF)], 26: [("속초 여행", 0x2F6BFF)], 29: [("위내시경 10:20", 0x2EB67D)], 30: [("화상 면접 14:00", 0x7B5BB5)], 31: [("부산행 기차 09:12", 0xF08A24)]]
    let rowH: CGFloat = 112
    for i in 0..<35 {
        let x = 20 + cw * CGFloat(i % 7), y = top + 26 + rowH * CGFloat(i / 7), d = i - 1
        c.rect(x, y, cw, rowH, nil, stroke: rule)
        let label = d < 1 ? "\(30 + d)" : (d > 31 ? "\(d - 31)" : "\(d)"), out = d < 1 || d > 31
        if d == 22 { c.circle(x + 20, y + 19, 13, hex(0xD6453D)) }
        c.text(label, x + 20, y + 10, 13, d == 22 ? .white : (out ? hex(0xC6CAD0) : (i % 7 == 0 || d == 25 ? hex(0xD6453D) : (i % 7 == 6 ? hex(0x2F6BFF) : ink))), w: .medium, align: .center)
        for (k, e) in (ev[d] ?? []).enumerated() { let ey = y + 38 + CGFloat(k) * 24; c.rect(x + 5, ey, cw - 10, 21, hex(e.1, 0.16), r: 4); c.rect(x + 5, ey, 3, 21, hex(e.1)); c.text(e.0, x + 13, ey + 2, 11.5, ink, width: cw - 20, one: true) }
    }
}

func calWeek(_ c: Canvas) {
    c.fill(hex(0x17181C)); c.text("December 14 – 20, 2026", 28, 20, 22, .white, w: .bold); c.button("Today", c.w - 92, 20, 64, 30, hex(0x2A2C33), .white, r: 7)
    let left: CGFloat = 70, cw = (c.w - left - 16) / 7, top: CGFloat = 100, hh: CGFloat = 50
    for (i, d) in ["Mon 14", "Tue 15", "Wed 16", "Thu 17", "Fri 18", "Sat 19", "Sun 20"].enumerated() { c.text(d, left + cw * (CGFloat(i) + 0.5), 68, 13, i > 4 ? hex(0x7A808C) : hex(0xC8CCD4), w: .medium, align: .center); c.line(left + cw * CGFloat(i), top, left + cw * CGFloat(i), c.h, hex(0x2A2C33)) }
    for h in 0..<11 { let y = top + CGFloat(h) * hh; c.line(left, y, c.w, y, hex(0x2A2C33)); if h > 0 { c.text("\(h + 9):00", left - 10, y - 9, 11, hex(0x7A808C), align: .right) } }
    let ev: [(Int, CGFloat, CGFloat, String, String, UInt32)] = [(0, 10, 1, "Sprint planning", "10:00", 0x3D7DFF), (0, 14, 1, "1:1 with Mina", "14:00", 0x9B6DD7), (1, 11, 1.5, "Design review", "11:00 · Room 4", 0xE07A3F), (2, 9.5, 2, "Focus time", "No meetings", 0x3A3F4B), (2, 16.5, 1, "Dentist", "16:30", 0x2EA36B), (3, 13, 1, "Lunch with Theo", "13:00", 0xD9548C), (3, 15, 1, "Budget sync", "15:00", 0x3D7DFF), (4, 10, 1, "Demo rehearsal", "10:00", 0xE07A3F), (4, 18, 1, "Yoga class", "18:00", 0x2EA36B), (5, 12, 2, "Farmers market", "12:00", 0xD9548C)]
    for e in ev { let x = left + cw * CGFloat(e.0) + 3, y = top + (e.1 - 9) * hh + 1; c.rect(x, y, cw - 6, e.2 * hh - 3, hex(e.5, 0.92), r: 6); c.text(e.3, x + 7, y + 5, 12, .white, w: .semibold, width: cw - 18, one: true); c.text(e.4, x + 7, y + 23, 11, hex(0xFFFFFF, 0.8)) }
}

func calExam(_ c: Canvas) {
    c.fill(.white); c.text("2학기 기말고사 시간표", c.w / 2, 26, 24, ink, w: .bold, f: .neo, align: .center); c.text("물빛고등학교 2학년", c.w / 2, 62, 14, sub, f: .neo, align: .center)
    let rows = [["교시", "14일 (월)", "15일 (화)", "16일 (수)", "17일 (목)"], ["1교시  09:00", "국어", "수학", "영어", "통합과학"], ["2교시  10:20", "한국사", "자습", "통합사회", "기술·가정"], ["3교시  11:40", "정보", "제2외국어", "자습", "–"]]
    c.table(40, 104, [170, 160, 160, 160, 160], rows, rowH: 62, size: 16, fg: ink, head: .white, headBg: hex(0x3E5C76), grid: hex(0xC9D1DA), vertical: true, align: [.center, .center, .center, .center, .center], f: .neo) { r, k, s in s == "자습" || s == "–" ? hex(0xA7AEB8) : nil }
    c.text("· 시작 10분 전까지 자리에 앉아 주세요. 늦으면 들어갈 수 없습니다.", 44, 374, 14, sub, f: .neo); c.text("· 컴퓨터용 사인펜과 학생증을 가져오세요. 전자 기기는 모두 꺼서 제출합니다.", 44, 400, 14, sub, f: .neo)
}

// MARK: settings panels

func side(_ c: Canvas, _ items: [(String, String, UInt32)], _ active: Int, _ bg: NSColor, _ fg: NSColor, _ on: NSColor, _ onFg: NSColor, w: CGFloat, top: CGFloat = 56) {
    c.rect(0, 0, w, c.h, bg); c.lights(20, 22)
    for (i, k) in items.enumerated() { let y = top + CGFloat(i) * 34; if i == active { c.rect(8, y, w - 16, 30, on, r: 7) }; c.rect(18, y + 5, 20, 20, hex(k.2), r: 5); c.symbol(k.1, 28, y + 15, 11, .white); c.text(k.0, 46, y + 6, 13, i == active ? onFg : fg) }
}

func setDisplay(_ c: Canvas) {
    c.fill(hex(0x1E1F23)); side(c, [("일반", "gear", 0x7D828C), ("디스플레이", "sun.max.fill", 0x2F7DE0), ("소리", "speaker.wave.2.fill", 0xE0486B), ("배터리", "battery.100percent", 0x35B56A), ("키보드", "keyboard", 0x7D828C), ("네트워크", "network", 0x2F7DE0), ("손쉬운 사용", "figure.arms.open", 0x2F7DE0)], 1, hex(0x2A2B30), hex(0xD3D6DC), hex(0x2F6FE0), .white, w: 200)
    c.text("디스플레이", 228, 20, 17, .white, w: .bold)
    func box(_ y: CGFloat, _ h: CGFloat) { c.rect(224, y, c.w - 248, h, hex(0x292A2F), r: 10, stroke: hex(0x3A3C43)) }
    box(60, 116); for (i, n) in ["큰 글자", "기본", "넓은 공간"].enumerated() { let x = 250 + CGFloat(i) * 150; c.rect(x, 74, 110, 66, hex(0x3A5F8C), r: 6, stroke: i == 1 ? hex(0x4C8DFF) : nil, lw: 3); c.rect(x + 16, 88, [70, 54, 40][i], [30, 24, 18][i], hex(0xDDE6F2), r: 3); c.text(n, x + 55, 148, 12, i == 1 ? .white : hex(0xA3A8B2), align: .center) }
    let rows: [(String, String, Int)] = [("해상도", "1512 × 982", 0), ("밝기", "", 1), ("주변이 어두우면 자동으로 낮추기", "", 2), ("새로 고침 빈도", "120Hz", 0), ("블루라이트 줄이기", "해 질 녘부터 해 뜰 때까지", 0), ("색 프로파일", "컬러 LCD", 0), ("뚜껑을 닫아도 외부 모니터 켜 두기", "", 3)]
    box(190, CGFloat(rows.count) * 46)
    for (i, r) in rows.enumerated() { let y = 190 + CGFloat(i) * 46; if i > 0 { c.line(238, y, c.w - 38, y, hex(0x3A3C43)) }; c.text(r.0, 240, y + 13, 13.5, hex(0xE6E8EB)); let rx = c.w - 42
        switch r.2 { case 1: c.rect(rx - 220, y + 21, 220, 4, hex(0x4A4D55), r: 2); c.rect(rx - 220, y + 21, 150, 4, hex(0x4C8DFF), r: 2); c.circle(rx - 70, y + 23, 9, .white); case 2: c.toggle(rx - 38, y + 12, true, dark: true); case 3: c.toggle(rx - 38, y + 12, false, dark: true); default: c.text(r.1, rx, y + 13, 13.5, hex(0xA3A8B2), align: .right) } }
}

func setNotify(_ c: Canvas) {
    c.fill(hex(0xF5F5F7)); c.text("Notifications", 28, 22, 22, ink, w: .bold)
    c.rect(24, 66, c.w - 48, 186, .white, r: 10, stroke: rule)
    let top: [(String, String, Bool?)] = [("Show previews", "When unlocked", nil), ("Allow notifications while the screen is locked", "", true), ("Quiet hours", "22:00 – 07:00", nil), ("Let repeated calls through during quiet hours", "", false)]
    for (i, r) in top.enumerated() { let y = 66 + CGFloat(i) * 46; if i > 0 { c.line(40, y, c.w - 40, y, rule) }; c.text(r.0, 44, y + 13, 14, ink); if let o = r.2 { c.toggle(c.w - 82, y + 12, o) } else { c.text(r.1, c.w - 44, y + 13, 14, sub, align: .right) } }
    c.text("Application notifications", 28, 270, 14, ink, w: .semibold); c.rect(24, 300, c.w - 48, 260, .white, r: 10, stroke: rule)
    let apps: [(String, String, String, UInt32)] = [("Mail", "Badges, sounds, banners", "envelope.fill", 0x2F7DE0), ("Schedule", "Alerts, sounds", "bell.badge.fill", 0xE0486B), ("Team chat", "Badges only", "bubble.left.and.bubble.right.fill", 0x35B56A), ("Bank", "Banners", "building.columns.fill", 0x3E5C76), ("Games", "Off", "gamecontroller.fill", 0x8E8E93)]
    for (i, a) in apps.enumerated() { let y = 300 + CGFloat(i) * 52; if i > 0 { c.line(84, y, c.w - 40, y, rule) }; c.rect(42, y + 11, 30, 30, hex(a.3), r: 7); c.symbol(a.2, 57, y + 26, 14, .white); c.text(a.0, 86, y + 7, 14, ink, w: .medium); c.text(a.1, 86, y + 27, 12, sub); c.symbol("chevron.right", c.w - 48, y + 26, 11, hex(0xB5BAC2)) }
}

func setKeys(_ c: Canvas) {
    c.fill(hex(0xFAFAFB)); c.text("키보드 단축키", 28, 22, 20, ink, w: .bold); c.rect(28, 62, 260, 32, .white, r: 8, stroke: rule); c.symbol("magnifyingglass", 46, 78, 12, sub); c.text("찾기", 62, 69, 13, hex(0xA0A4AB))
    let rows: [(String, [String])] = [("화면 일부를 그림 파일로 저장", ["⇧", "⌘", "4"]), ("화면 일부를 클립보드로 복사", ["⌃", "⇧", "⌘", "4"]), ("한글과 영문 바꾸기", ["⌃", "Space"]), ("같은 앱의 다음 창으로 이동", ["⌘", "`"]), ("빠른 찾기 열기", ["⌥", "Space"]), ("멈춘 앱 끝내기", ["⌥", "⌘", "Esc"]), ("이모지 넣기", ["⌃", "⌘", "Space"]), ("화면 잠그기", ["⌃", "⌘", "Q"])]
    c.rect(28, 108, c.w - 56, CGFloat(rows.count) * 44, .white, r: 10, stroke: rule)
    for (i, r) in rows.enumerated() {
        let y = 108 + CGFloat(i) * 44; if i > 0 { c.line(44, y, c.w - 44, y, rule) }; c.text(r.0, 48, y + 12, 14, ink); var x = c.w - 46
        for k in r.1.reversed() { let kw = max(28, c.width(k, 13, w: .medium) + 16); x -= kw; c.rect(x, y + 9, kw, 26, hex(0xF3F4F6), r: 6, stroke: hex(0xD0D4DA)); c.text(k, x + kw / 2, y + 13, 13, ink, w: .medium, align: .center); x -= 6 }
    }
    c.button("기본값으로 되돌리기", 28, c.h - 50, 160, 32, .white, ink, stroke: hex(0xD0D4DA))
}

func setRouter(_ c: Canvas) {
    c.fill(hex(0xEEF1F4)); c.rect(0, 0, c.w, 50, hex(0x24303C)); c.symbol("wifi.router.fill", 32, 25, 17, hex(0x6CD0FF)); c.text("공유기 관리 페이지", 54, 14, 15, .white, w: .bold, f: .gothic); c.text("192.168.0.1", c.w - 24, 15, 13, hex(0x9DB0C1), f: .gothic, align: .right)
    c.rect(0, 50, 190, c.h - 50, .white); for (i, t) in ["상태 요약", "인터넷 연결", "무선 (Wi-Fi)", "포트 포워딩", "보안", "펌웨어 업데이트", "다시 시작"].enumerated() { let y = 66 + CGFloat(i) * 38; if i == 3 { c.rect(0, y - 4, 190, 34, hex(0xE4F1FA)); c.rect(0, y - 4, 4, 34, hex(0x1B86C4)) }; c.text(t, 24, y + 3, 14, i == 3 ? hex(0x1B86C4) : ink, f: .gothic) }
    c.text("포트 포워딩", 220, 70, 20, ink, w: .bold, f: .gothic); c.text("외부에서 들어온 연결을 집 안의 기기로 보냅니다.", 220, 102, 13, sub, f: .gothic)
    let rows = [["사용", "이름", "외부 포트", "내부 IP", "내부 포트", "종류"], ["켜짐", "nas", "5001", "192.168.0.20", "5001", "TCP"], ["켜짐", "web", "443", "192.168.0.31", "8443", "TCP"], ["꺼짐", "ssh", "2222", "192.168.0.31", "22", "TCP"], ["켜짐", "game", "27015", "192.168.0.44", "27015", "UDP"]]
    c.rect(220, 132, c.w - 244, 200, .white); c.table(220, 132, [80, 110, 110, 160, 110, 86], rows, rowH: 40, size: 13.5, fg: ink, head: hex(0x44566A), headBg: hex(0xDFE7EE), grid: hex(0xD5DCE3), vertical: true, f: .gothic) { r, k, s in s == "켜짐" ? hex(0x1D8F4E) : (s == "꺼짐" ? hex(0xB0453C) : nil) }
    c.button("규칙 추가", 220, 350, 110, 36, hex(0x1B86C4), .white, r: 4, f: .gothic); c.button("저장", 342, 350, 80, 36, .white, ink, r: 4, stroke: hex(0xB8C2CC), f: .gothic)
    c.text("무선 이름 haneul_5G · 암호화 WPA3 · 연결된 기기 9대", 220, 412, 13, sub, f: .gothic)
}

func setStorage(_ c: Canvas) {
    c.fill(hex(0xF7F7F9)); c.text("저장 공간", 28, 22, 20, ink, w: .bold); c.rect(24, 64, c.w - 48, 128, .white, r: 12, stroke: rule); c.text("내장 디스크", 44, 78, 15, ink, w: .semibold); c.text("512GB 중 478GB 사용", c.w - 44, 79, 13.5, hex(0xD6453D), w: .medium, align: .right)
    let parts: [(String, CGFloat, UInt32)] = [("사진", 142, 0xF2A93B), ("앱", 96, 0xE0486B), ("문서", 88, 0x2F7DE0), ("시스템 데이터", 104, 0x8E8E93), ("휴지통", 48, 0x35B56A)]
    var x: CGFloat = 44; let full = c.w - 88
    c.rect(44, 110, full, 26, hex(0xE7E8EC), r: 5)
    for p in parts { let pw = full * p.1 / 512; c.rect(x, 110, pw - 1, 26, hex(p.2)); x += pw }
    x = 44; for p in parts { c.circle(x + 5, 162, 5, hex(p.2)); c.text(p.0, x + 16, 152, 12.5, ink); x += c.width(p.0, 12.5) + 44 }
    c.text("추천", 28, 212, 15, ink, w: .semibold); c.rect(24, 240, c.w - 48, 156, .white, r: 12, stroke: rule)
    for (i, r) in [("휴지통 비우기", "30일 넘게 들어 있던 항목을 지워 48GB를 되찾습니다.", "비우기…"), ("큰 파일 살펴보기", "내려받은 뒤 한 번도 열지 않은 영상과 설치 파일을 모아 보여 줍니다.", "보기…")].enumerated() { let y = 240 + CGFloat(i) * 78; if i > 0 { c.line(44, y, c.w - 44, y, rule) }; c.text(r.0, 44, y + 15, 14, ink, w: .medium); c.text(r.1, 44, y + 38, 12.5, sub); c.button(r.2, c.w - 124, y + 24, 82, 30, hex(0xEFF0F3), ink) }
}
