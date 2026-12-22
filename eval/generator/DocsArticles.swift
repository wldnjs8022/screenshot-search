import AppKit

func artRain(_ c: Canvas) {
    c.fill(.white); c.text("가람일보", 40, 18, 26, hex(0x14213D), f: .myungjo); for (i, t) in ["정치", "경제", "사회", "국제", "문화"].enumerated() { c.text(t, 480 + CGFloat(i) * 62, 26, 14, i == 2 ? hex(0xB3261E) : ink, w: i == 2 ? .bold : .regular) }; c.line(40, 64, c.w - 40, 64, ink, 2)
    c.text("밤사이 시간당 70㎜ 물폭탄… 지하차도 4곳 통제", 40, 84, 30, ink, w: .bold, f: .neo); c.text("중부 지방 주민 84명 대피, 오늘 밤까지 최대 120㎜ 더 내릴 듯", 40, 132, 17, hex(0x3C4046), f: .neo); c.text("이서진 기자   입력 2026.07.18. 오전 6:21", 40, 164, 12.5, sub)
    c.clip(40, 196, 560, 210) {
        c.gradient(40, 196, 560, 210, [hex(0x5C6672), hex(0x9AA5AE)]); for i in 0..<7 { let bx = 40 + CGFloat(i) * 84; c.rect(bx, 236 + CGFloat((i * 37) % 40), 70, 120, hex(0x434C57)) }; c.rect(40, 334, 560, 72, hex(0x7B6A55)); for i in 0..<9 { c.arc(70 + CGFloat(i) * 64, 356 + CGFloat(i % 3) * 14, 20, 3.5, 5.9, hex(0x9A8A74), 2) }
        c.rect(236, 318, 128, 28, hex(0xC94F3D), r: 10); c.poly([(258, 320), (278, 296), (326, 296), (344, 320)], fill: hex(0xC94F3D)); c.poly([(268, 319), (283, 302), (300, 302), (300, 319)], fill: hex(0xBFD3DF)); c.poly([(306, 319), (306, 302), (322, 302), (334, 319)], fill: hex(0xBFD3DF)); c.rect(226, 342, 150, 14, hex(0x7B6A55))
        var g = Rng(12); for _ in 0..<150 { let x = g.range(30, 610), y = g.range(190, 400); c.line(x, y, x - 5, y + 16, hex(0xDDE6EC, 0.55), 1) }
    }
    c.text("18일 새벽 물에 잠긴 도로에 승용차가 서 있다.", 40, 412, 12, sub)
    var y: CGFloat = 446
    for p in ["18일 새벽 중부 지방에 시간당 70㎜가 넘는 비가 쏟아지면서 하천이 넘치고 도로가 물에 잠겼다. 소방 당국은 오전 5시까지 침수 신고 312건이 들어왔고, 주민 84명이 가까운 학교로 몸을 옮겼다고 밝혔다.", "지하차도 네 곳과 강변 산책로는 전면 통제됐다. 열차 두 개 노선은 선로에 흙이 쓸려 내려와 첫차부터 운행을 멈췄다가 오전 8시에 다시 움직이기 시작했다.", "기상 당국은 비구름이 남쪽으로 천천히 내려가고 있어 오늘 밤까지 지역에 따라 최대 120㎜가 더 내릴 수 있다고 내다봤다."] { y = c.text(p, 40, y, 16, hex(0x22262B), f: .myungjo, width: 560, lh: 1.65, wrap: .char) + 12 }
    c.text("많이 본 글", 640, 196, 16, ink, w: .bold, f: .neo); c.line(640, 224, c.w - 40, 224, ink); y = 236
    for (i, t) in ["출근길 버스 어디로 돌아가나", "반지하 배수펌프 빌리는 법", "내일 낮 기온 33도까지 올라", "쌀값 석 달째 내림세", "동네 책방에서 밤새 읽기"].enumerated() { c.text("\(i + 1)", 640, y, 16, hex(0xB3261E), w: .bold); y = c.text(t, 662, y, 14, ink, f: .neo, width: 178) + 12 }
    c.rect(640, 440, 200, 150, hex(0xF2F4F7), r: 6); c.text("광고", 740, 456, 11, hex(0xA0A6AE), align: .center); c.text("제습기 하루 만에 도착", 740, 498, 15, ink, w: .semibold, align: .center); c.text("119,000원부터", 740, 524, 14, hex(0xB3261E), align: .center)
}

func artSleep(_ c: Canvas) {
    c.fill(hex(0xFDFDFB)); c.text("건강하게 사는 법", 60, 28, 13, hex(0x3A7D6B), w: .semibold); c.text("자기 두 시간 전에는\n휴대전화를 내려놓자", 60, 54, 32, ink, w: .bold, lh: 1.35); c.text("글 정하람   3분이면 읽어요", 60, 150, 13, sub)
    c.gradient(560, 40, 240, 130, [hex(0x1C2B52), hex(0x4A5F9E)], r: 14); c.circle(740, 80, 22, hex(0xFFE9A8)); c.circle(750, 74, 19, hex(0x263763)); for (x, y) in [(600, 66), (640, 92), (676, 60), (612, 112), (700, 118)] as [(CGFloat, CGFloat)] { c.circle(x, y, 1.8, .white) }; c.rect(590, 134, 130, 12, hex(0xE8EDF9), r: 6); c.rect(596, 122, 38, 14, .white, r: 7)
    var y: CGFloat = 196
    for p in ["밤늦게까지 밝은 화면을 보면 멜라토닌이 늦게 나와 눈을 감아도 한참 뒤척이게 된다. 화면을 어둡게 하는 것만으로는 부족하다는 연구도 있다.", "커피는 오후 2시 전에만 마시자. 카페인은 몸에서 절반이 빠지는 데만 다섯 시간쯤 걸린다. 침실 온도는 18~20도가 알맞다.", "주말에 몰아서 자는 습관은 오히려 월요일을 힘들게 한다. 쉬는 날에도 평소와 한 시간 넘게 차이 나지 않게 일어나는 편이 낫다."] { y = c.text(p, 60, y, 17, hex(0x2B2F34), width: 740, lh: 1.7) + 14 }
    c.rect(60, y + 4, 740, 138, hex(0xEEF6F3), r: 12); c.text("오늘 밤 해 볼 세 가지", 84, y + 20, 16, hex(0x25604F), w: .bold); var yy = y + 50; for t in ["알람 시계는 손이 닿지 않는 곳에 두기", "눕기 전 10분 동안 종이책 읽기", "저녁 운동은 세 시간 전에 끝내기"] { c.symbol("moon.fill", 92, yy + 10, 10, hex(0x3A7D6B)); c.text(t, 108, yy, 14.5, ink); yy += 26 }
}

func artCoral(_ c: Canvas) {
    c.fill(.white); c.text("THE TIDEWATER REVIEW", c.w / 2, 20, 17, ink, w: .bold, f: .times, align: .center, track: 3); c.line(50, 54, c.w - 50, 54, ink, 1); c.text("SCIENCE", 50, 70, 12, hex(0x0F766E), w: .bold, track: 1.2)
    c.text("Reefs bounce back faster where fishing is banned", 50, 92, 32, ink, w: .bold, f: .times); c.text("A ten-year survey of 46 sites suggests that leaving the fish alone helps the coral.", 50, 140, 17, sub, f: .times); c.text("By Nora Ellison · September 4, 2026", 50, 172, 13, sub)
    c.clip(50, 204, 340, 230, r: 4) { c.gradient(50, 204, 340, 230, [hex(0x1FA2C4), hex(0x0B4F6C)]); c.rect(50, 402, 340, 32, hex(0xD9C08E)); var g = Rng(8)
        for i in 0..<9 { let x = 66 + CGFloat(i) * 38, col = [hex(0xFF7F6B), hex(0xF7B267), hex(0xC86FC9), hex(0xFF9EB5)][i % 4]; for k in 0..<5 { let a = -1.57 + CGFloat(k - 2) * 0.32, l = g.range(40, 86); c.line(x, 410, x + cos(a) * l, 410 + sin(a) * l, col, 7); c.circle(x + cos(a) * l, 410 + sin(a) * l, 5, col) } }
        for (x, y, k) in [(120, 250, 0xFFD23F), (210, 280, 0xFFFFFF), (300, 240, 0xFFD23F), (260, 310, 0xF26CA7)] as [(CGFloat, CGFloat, UInt32)] { c.ellipse(x, y, 26, 13, hex(k)); c.poly([(x + 2, y + 6), (x - 9, y), (x - 9, y + 13)], fill: hex(k)) } }
    c.text("Healthy coral inside a protected bay.", 50, 440, 12, sub, f: .times)
    var y: CGFloat = 200
    for p in ["Coral reefs inside marine reserves recovered from bleaching almost twice as fast as reefs that stayed open to fishing, according to a survey published this week.", "The likely reason is seaweed. Where parrotfish and other grazers are common, they keep algae short, and young coral finds bare rock to settle on. Where they are caught, algae takes over within months."] { y = c.text(p, 416, y, 16, ink, f: .times, width: 414, lh: 1.5) + 12 }
    y = max(y, 470)
    _ = c.text("Protection did not prevent damage during the hottest summers. It mattered afterwards. Eight years after the 2016 heat wave, coral cover in the reserves had returned to 81 percent of its earlier level, against 43 percent elsewhere. The authors warn that recovery will slow if heat waves arrive more often than once a decade.", 50, y, 16, ink, f: .times, width: 780, lh: 1.5)
}

func artCache(_ c: Canvas) {
    c.fill(hex(0x16181D)); c.text("느린 개발 노트", 60, 26, 14, hex(0x7FB4FF), w: .semibold); c.text("캐시는 언제 지워야 할까", 60, 58, 32, .white, w: .bold); c.text("2026년 10월 2일 · 백엔드 · 6분", 60, 108, 13, hex(0x7D8492))
    var y: CGFloat = 146; let f = hex(0xC9CED8)
    for p in ["캐시 유효 시간(TTL)을 짧게 잡으면 원본 서버가 바빠지고, 길게 잡으면 사용자가 낡은 값을 본다. 우리 팀은 상품 가격이 바뀐 뒤에도 10분 동안 예전 가격이 보인다는 문의를 받고 나서야 이 문제를 진지하게 들여다봤다.", "먼저 해 본 방법은 값이 바뀔 때마다 직접 지우는 것이었다. 하지만 지우는 요청이 중간에 사라지면 아무도 모른 채 낡은 값이 남았다. 그래서 stale-while-revalidate 방식을 섞기로 했다."] { y = c.text(p, 60, y, 16, f, width: 740, lh: 1.7, wrap: .char) + 14 }
    c.rect(60, y, 740, 88, hex(0x0E1014), r: 8, stroke: hex(0x2A2E37)); c.text("Cache-Control: max-age=60, stale-while-revalidate=300", 80, y + 16, 14, hex(0x9BE7C4), f: .menlo); c.text("Surrogate-Key: product-18842 price", 80, y + 46, 14, hex(0x9BE7C4), f: .menlo); y += 106
    y = c.text("한꺼번에 만료되어 요청이 몰리는 일(thundering herd)을 피하려고 유효 시간에 무작위 값을 최대 15초까지 더했다. 적용한 뒤 원본 서버로 가는 요청은 38% 줄었다.", 60, y, 16, f, width: 740, lh: 1.7, wrap: .char) + 14
    c.rect(60, y + 4, 4, 48, hex(0x7FB4FF)); c.text("낡은 값을 잠깐 보여 주는 편이 빈 화면보다 낫다.", 80, y + 14, 17, .white, w: .medium)
}

func artLease(_ c: Canvas) {
    c.fill(.white); c.text("처음 하는 독립", 48, 26, 13, hex(0x8A5CF6), w: .semibold); c.text("전세 계약 전에 꼭 볼 다섯 가지", 48, 52, 28, ink, w: .bold); c.text("도장 찍기 전에 이 목록만은 하나씩 짚어 보세요.", 48, 98, 15, sub)
    let k: [(String, String)] = [("등기부등본 떼어 보기", "근저당이 얼마나 잡혀 있는지, 빚과 보증금을 더한 금액이 시세의 70%를 넘지 않는지 본다."), ("주인이 맞는지 확인하기", "신분증 이름과 등기부에 적힌 소유자가 같은지 본다. 대리인이 나왔다면 위임장도 챙긴다."), ("전입신고와 확정일자", "이사한 날 바로 주민센터에 가거나 온라인으로 처리한다. 하루만 늦어도 순위가 밀릴 수 있다."), ("보증금 반환 보증", "나중에 돌려받지 못할 때를 대비해 가입할 수 있는 곳인지 미리 알아본다."), ("특약은 글로 남기기", "고쳐 주기로 한 곳, 나가는 날짜처럼 말로 정한 내용은 계약서에 적는다.")]
    var y: CGFloat = 142
    for (i, r) in k.enumerated() { c.rect(48, y, c.w - 96, 92, hex(0xFAF8FF), r: 10); c.text("\(i + 1)", 82, y + 24, 28, hex(0x8A5CF6), w: .heavy, f: .round, align: .center); c.text(r.0, 118, y + 13, 17, ink, w: .bold); c.text(r.1, 118, y + 41, 14, hex(0x4B5563), width: 610, wrap: .char); y += 104 }
}

func artPaper(_ c: Canvas) {
    c.fill(hex(0x55585E)); c.rect(40, 0, c.w - 80, c.h, .white); let L: CGFloat = 86, R: CGFloat = 484, cw: CGFloat = 370
    c.text("Street Trees and Night-Time Heat in Mid-Sized Cities", c.w / 2, 40, 22, ink, w: .bold, f: .times, align: .center); c.text("Anonymous submission", c.w / 2, 76, 14, ink, f: .times, align: .center)
    c.text("Abstract", L + cw / 2, 112, 14, ink, w: .bold, f: .times, align: .center); var y: CGFloat = 138; let s: CGFloat = 12.5
    y = c.text("Cities stay warm long after sunset because paving and walls release the heat they stored during the day. We measured air temperature every ten minutes at 64 street corners in three mid-sized cities over two summers. Corners with more than forty percent tree canopy were 1.9 degrees cooler at two in the morning than corners with none, even after accounting for building height and traffic.", L, y, s, ink, f: .times, width: cw, lh: 1.4) + 12
    c.text("1  Introduction", L, y, 15, ink, w: .bold, f: .times); y += 28
    y = c.text("Hot nights are harder on health than hot afternoons because the body has no chance to recover. Planting trees is a common response, yet most studies report daytime shade only and say little about the hours when people try to sleep.", L, y, s, ink, f: .times, width: cw, lh: 1.4) + 8
    y = c.text("Trees could even trap warm air beneath their crowns on still nights. Whether cooling or trapping dominates has not been settled for streets narrower than twelve metres.", L, y, s, ink, f: .times, width: cw, lh: 1.4) + 12
    c.text("2  Sites", L, y, 15, ink, w: .bold, f: .times); y += 28
    _ = c.text("We chose corners in pairs that differed in canopy but matched in street width, surface and distance from parks. Sensors were fixed three metres above the ground on lamp posts and shielded from direct light.", L, y, s, ink, f: .times, width: cw, lh: 1.4)
    c.text("Table 1: Air temperature at 2 a.m., July and August.", R + cw / 2, 116, s, ink, f: .times, align: .center); c.line(R, 140, R + cw, 140, ink, 1.4)
    y = 142; for (i, r) in [["Canopy", "Corners", "Mean °C", "Difference"], ["None", "16", "27.4", "–"], ["1–20%", "18", "26.9", "−0.5"], ["21–40%", "15", "26.2", "−1.2"], ["Over 40%", "15", "25.5", "−1.9"]].enumerated() { for (k, v) in r.enumerated() { c.text(v, k == 0 ? R + 4 : R + [0, 190, 280, 366][k], y + 3, s, ink, w: i == 0 ? .bold : .regular, f: .times, align: k == 0 ? .left : .right) }; y += 24; if i == 0 { c.line(R, y, R + cw, y, ink, 0.8) } }
    c.line(R, y, R + cw, y, ink, 1.4); y += 20
    c.text("3  Method", R, y, 15, ink, w: .bold, f: .times); y += 28
    y = c.text("We fitted a mixed model with corner and night as random effects. Wind speed entered as an interaction, since trapping is expected only when the air is still.", R, y, s, ink, f: .times, width: cw, lh: 1.4) + 12
    c.text("4  Results", R, y, 15, ink, w: .bold, f: .times); y += 28
    y = c.text("Cooling grew steadily with canopy and did not reverse on still nights. The effect was strongest on east-west streets, where walls face the afternoon sun.", R, y, s, ink, f: .times, width: cw, lh: 1.4) + 8
    _ = c.text("Young trees gave little relief. Canopy rather than the number of trunks explained the difference, which suggests protecting mature trees before planting new ones.", R, y, s, ink, f: .times, width: cw, lh: 1.4)
    c.text("1", c.w / 2, c.h - 34, 12, ink, f: .times, align: .center)
}
