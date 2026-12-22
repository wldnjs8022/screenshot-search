import AppKit

let ink = hex(0x1C1E21), sub = hex(0x6B7280), rule = hex(0xE5E7EB), paper = hex(0xFFFFFF)
let dInk = hex(0xE6E8EB), dSub = hex(0x9AA1AC), dRule = hex(0x343842), dBg = hex(0x1B1D22), dPanel = hex(0x25282F)

func checks(_ c: Canvas, _ items: [String], _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ color: NSColor, _ fg: NSColor, size: CGFloat = 13.5) -> CGFloat {
    var cy = y
    for i in items {
        c.symbol("checkmark", x + 6, cy + 10, 10, color, w: .bold)
        cy = c.text(i, x + 22, cy, size, fg, width: width - 22) + 8
    }
    return cy
}

func priceCloud(_ c: Canvas) {
    c.fill(paper)
    var y = c.browser(["구름창고 | 요금표", "받은편지함 (12)", "11월 회의록"], active: 0, url: "gureum-box.example/pricing")
    let blue = hex(0x2F6BFF)
    c.symbol("cloud.fill", 60, y + 30, 20, blue); c.text("구름창고", 80, y + 18, 17, ink, w: .bold)
    for (i, t) in ["기능", "요금표", "도움말", "고객 이야기"].enumerated() { c.text(t, 220 + CGFloat(i) * 92, y + 20, 14, i == 1 ? blue : sub, w: i == 1 ? .semibold : .regular) }
    c.text("로그인", 960, y + 20, 14, sub); c.button("무료로 시작", 1030, y + 13, 104, 34, blue, .white, r: 8)
    y += 60; c.line(0, y, c.w, y, rule)
    c.text("팀 규모에 맞는 저장 공간을 고르세요", c.w / 2, y + 34, 30, ink, w: .bold, align: .center)
    c.text("모든 플랜은 14일 동안 무료로 써 볼 수 있습니다. 카드 등록은 필요 없어요.", c.w / 2, y + 84, 15, sub, align: .center)
    let cards: [(String, String, String, String, [String], String)] = [
        ("개인", "월 4,900원", "", "혼자 쓰는 사진과 문서를 위해", ["저장 공간 200GB", "기기 3대까지 동기화", "지운 파일 30일 보관"], "시작하기"),
        ("팀", "월 12,000원", "1인당", "함께 일하는 5명부터 50명까지", ["저장 공간 2TB", "공유 폴더 무제한", "관리자 콘솔", "지운 파일 180일 보관"], "팀으로 시작하기"),
        ("기업", "별도 문의", "", "보안 규정이 있는 큰 조직", ["용량 제한 없음", "접속 기록 감사", "전담 매니저"], "상담 신청"),
    ]
    for (i, k) in cards.enumerated() {
        let x = 95 + CGFloat(i) * 340, top = y + 132, hot = i == 1
        c.rect(x, top, 310, 344, paper, r: 14, stroke: hot ? blue : rule, lw: hot ? 2 : 1)
        if hot { c.button("가장 인기", x + 214, top + 18, 76, 24, hex(0xE7EEFF), blue, r: 12, size: 12, w: .semibold) }
        c.text(k.0, x + 24, top + 18, 17, ink, w: .bold)
        c.text(k.1, x + 24, top + 50, 27, ink, w: .bold)
        if !k.2.isEmpty { c.text(k.2, x + 196, top + 64, 13, sub) }
        c.text(k.3, x + 24, top + 94, 13, sub)
        _ = checks(c, k.4, x + 24, top + 132, 262, blue, ink)
        c.button(k.5, x + 24, top + 284, 262, 40, hot ? blue : hex(0xF1F4F9), hot ? .white : ink, r: 8, size: 14)
    }
    c.text("부가세 별도 · 1년 치를 한 번에 결제하면 20% 할인", c.w / 2, y + 496, 13, sub, align: .center)
}

func priceNotes(_ c: Canvas) {
    c.fill(hex(0xFBFAF7))
    let y = c.browser(["Pricing – Pinewood Notes", "New tab"], active: 0, url: "pinewood-notes.example/pricing")
    let green = hex(0x2F6B4F)
    c.symbol("tree.fill", 54, y + 30, 18, green); c.text("Pinewood Notes", 72, y + 18, 16, green, w: .bold, f: .serif)
    for (i, t) in ["Product", "Templates", "Pricing", "Blog"].enumerated() { c.text(t, 640 + CGFloat(i) * 88, y + 20, 13.5, i == 2 ? ink : sub, w: i == 2 ? .semibold : .regular) }
    c.text("Sign in", 1010, y + 20, 13.5, ink)
    c.text("Simple pricing for people who write", c.w / 2, y + 76, 32, ink, w: .semibold, f: .serif, align: .center)
    c.rect(400, y + 136, 280, 36, hex(0xEDEBE4), r: 18); c.rect(404, y + 140, 104, 28, paper, r: 14)
    c.text("Monthly", 456, y + 144, 13, ink, w: .medium, align: .center); c.text("Yearly (save 17%)", 594, y + 144, 13, sub, align: .center)
    let cards: [(String, String, String, [String], String)] = [
        ("Free", "$0", "forever", ["3 notebooks", "Sync across 2 devices", "Export to Markdown"], "Get started"),
        ("Plus", "$6", "per month", ["Unlimited notebooks", "Offline access", "Version history for 90 days", "Voice memos"], "Try Plus"),
        ("Team", "$14", "per member / month", ["Shared workspaces", "Comments and mentions", "Single sign-on", "Priority support"], "Contact us"),
    ]
    for (i, k) in cards.enumerated() {
        let x = 80 + CGFloat(i) * 315, top = y + 198
        c.rect(x, top, 290, 300, paper, r: 12, stroke: hex(0xE3E0D6))
        c.text(k.0, x + 24, top + 20, 16, green, w: .semibold)
        c.text(k.1, x + 24, top + 46, 34, ink, w: .bold, f: .serif)
        c.text(k.2, x + 32 + c.width(k.1, 34, w: .bold, f: .serif), top + 67, 13, sub)
        _ = checks(c, k.3, x + 24, top + 112, 250, green, ink)
        c.button(k.4, x + 24, top + 244, 242, 36, i == 1 ? green : hex(0xEFF3EE), i == 1 ? .white : green, r: 18)
    }
    c.text("Can I cancel anytime?", 80, y + 524, 15, ink, w: .semibold)
    c.text("Yes. Your notes stay readable after your plan ends, and you can export them whenever you like.", 80, y + 548, 13.5, sub)
}

func priceDesign(_ c: Canvas) {
    c.fill(hex(0x14151A))
    c.gradient(0, 0, c.w, 6, [hex(0xFF6A88), hex(0x8E7BFF)], horizontal: true)
    c.text("모아캔버스", 48, 32, 17, .white, w: .bold)
    c.text("요금제 비교", 48, 72, 30, .white, w: .bold)
    c.text("한 달 단위로 바꾸거나 멈출 수 있어요", 48, 118, 14, hex(0x9BA0AD))
    c.rect(950, 78, 202, 38, hex(0x23252D), r: 19); c.rect(954, 82, 96, 30, hex(0x8E7BFF), r: 15)
    c.text("월간", 1002, 88, 13, .white, w: .semibold, align: .center); c.text("연간", 1100, 88, 13, hex(0x9BA0AD), align: .center)
    let names = ["무료", "베이직", "프로", "스튜디오"], prices = ["0원", "9,900원", "19,900원", "49,000원"], btn = ["이용 중", "바꾸기", "바꾸기", "바꾸기"]
    c.rect(748, 160, 200, 592, hex(0x1F1D33), r: 14, stroke: hex(0x8E7BFF, 0.6))
    for i in 0..<4 {
        let x = 348 + CGFloat(i) * 200
        c.text(names[i], x + 100, 180, 16, .white, w: .semibold, align: .center)
        c.text(prices[i], x + 100, 206, 24, .white, w: .bold, align: .center)
        c.button(btn[i], x + 40, 250, 120, 34, i == 2 ? hex(0x8E7BFF) : hex(0x2A2D37), i == 0 ? hex(0x7A7F8C) : .white, r: 17)
    }
    let rows: [[String]] = [
        ["프로젝트 수", "3개", "20개", "무제한", "무제한"], ["함께 편집하는 인원", "1명", "3명", "10명", "50명"], ["내 글꼴 올리기", "–", "v", "v", "v"],
        ["투명 배경으로 내보내기", "–", "–", "v", "v"], ["작업 이력 되돌리기", "7일", "30일", "1년", "영구"], ["인쇄용 CMYK 파일", "–", "–", "v", "v"],
        ["템플릿 5,000종", "일부", "전체", "전체", "전체"], ["고객 지원", "커뮤니티", "이메일", "이메일", "전화"],
    ]
    var y: CGFloat = 310
    for r in rows {
        c.line(48, y, 1152, y, hex(0x2A2D37))
        c.text(r[0], 48, y + 17, 14, hex(0xC9CDD6))
        for i in 1...4 {
            let x = 348 + CGFloat(i - 1) * 200 + 100
            if r[i] == "v" { c.symbol("checkmark", x, y + 27, 13, hex(0x9F8FFF), w: .bold) } else { c.text(r[i], x, y + 17, 14, r[i] == "–" ? hex(0x5B606C) : .white, align: .center) }
        }
        y += 54
    }
}

func priceHosting(_ c: Canvas) {
    c.fill(hex(0xF6F8FA))
    c.rect(0, 0, c.w, 58, hex(0x12304A)); c.symbol("server.rack", 40, 29, 17, hex(0x7FD1C7)); c.text("달빛호스팅", 60, 18, 16, .white, w: .bold)
    for (i, t) in ["가상 서버", "도메인", "SSL 인증서", "고객센터"].enumerated() { c.text(t, 620 + CGFloat(i) * 112, 20, 13.5, i == 0 ? .white : hex(0xA9BDCC)) }
    c.text("가상 서버 요금 안내", 40, 86, 24, ink, w: .bold, f: .neo)
    c.text("모든 상품은 시간 단위로 계산하며, 한 달 요금을 넘지 않습니다.", 40, 122, 14, sub, f: .neo)
    let rows = [["상품", "vCPU", "메모리", "SSD", "전송량", "월 이용료"], ["Nano", "1", "1GB", "25GB", "1TB", "5,500원"], ["Small", "1", "2GB", "50GB", "2TB", "11,000원"],
                ["Medium", "2", "4GB", "80GB", "4TB", "22,000원"], ["Large", "4", "8GB", "160GB", "5TB", "44,000원"], ["XLarge", "8", "16GB", "320GB", "6TB", "88,000원"]]
    c.rect(40, 160, 1020, 264, paper, r: 8, stroke: rule)
    c.table(40, 160, [200, 130, 160, 160, 160, 210], rows, rowH: 44, size: 14, fg: ink, head: hex(0x44566A), headBg: hex(0xEAF0F5), grid: rule, align: [.left, .right, .right, .right, .right, .right], f: .neo)
    c.text("기본 전송량을 넘기면 1GB마다 80원이 더해집니다.", 40, 446, 13.5, sub, f: .neo)
    c.text("스냅샷 백업은 월 2,200원, 고정 IP는 월 1,100원에 추가할 수 있습니다. 설치비는 받지 않습니다.", 40, 470, 13.5, sub, f: .neo)
    c.button("서버 만들기", 40, 510, 140, 42, hex(0x178F80), .white, r: 6, size: 14); c.button("견적서 받기", 194, 510, 130, 42, paper, hex(0x178F80), r: 6, size: 14, stroke: hex(0x178F80))
}

func priceGym(_ c: Canvas) {
    c.gradient(0, 0, c.w, c.h, [hex(0x111111), hex(0x3A0D0D)])
    c.rect(0, 0, c.w, 10, hex(0xFFD21F))
    c.text("튼튼체육관", 40, 38, 20, hex(0xFFD21F), w: .heavy)
    c.text("새해맞이 회원권 할인", 40, 76, 40, .white, w: .heavy)
    c.text("1월 10일까지 등록하시는 분께 드리는 가격입니다", 40, 142, 16, hex(0xD9C9C9))
    let rows = [("1개월", "88,000원", ""), ("3개월", "210,000원", "한 달 70,000원"), ("6개월", "360,000원", "한 달 60,000원"), ("12개월", "600,000원", "한 달 50,000원")]
    var y: CGFloat = 192
    for (i, r) in rows.enumerated() {
        c.rect(40, y, c.w - 80, 74, i == 3 ? hex(0xFFD21F) : hex(0xFFFFFF, 0.09), r: 12)
        let f = i == 3 ? hex(0x1B1B1B) : NSColor.white
        c.text(r.0, 64, y + 20, 22, f, w: .bold); c.text(r.1, c.w - 64, y + (r.2.isEmpty ? 20 : 10), 24, f, w: .heavy, align: .right)
        if !r.2.isEmpty { c.text(r.2, c.w - 64, y + 46, 13, i == 3 ? hex(0x5A4A00) : hex(0xC9B5B5), align: .right) }
        y += 86
    }
    c.text("개인 지도 10회  550,000원", 40, y + 10, 18, .white, w: .semibold)
    c.text("운동복과 수건 제공 · 개인 사물함 월 10,000원", 40, y + 44, 15, hex(0xD9C9C9))
    c.line(40, y + 82, c.w - 40, y + 82, hex(0xFFFFFF, 0.2))
    c.text("평일 06:00 – 23:00    주말 09:00 – 18:00", 40, y + 96, 15, .white); c.text("문의 02-000-4521", 40, y + 122, 15, hex(0xFFD21F), w: .semibold)
}

// MARK: error dialogs

func errDisk(_ c: Canvas) {
    c.fill(hex(0xECECEE))
    c.rect(20, 18, 440, 176, hex(0xF7F7F9), r: 14, stroke: hex(0x000000, 0.1), shadow: 20)
    c.symbol("externaldrive.fill", 68, 74, 40, hex(0x8D939D)); c.symbol("exclamationmark.triangle.fill", 88, 94, 20, hex(0xF5B400), inner: hex(0x2B2B2B))
    let y = c.text("‘백업용 SSD’ 디스크를 추출할 수 없습니다.", 118, 44, 14, ink, w: .bold, width: 320)
    c.text("다른 프로그램이 이 디스크의 파일을 사용하고 있습니다. 열려 있는 파일을 모두 닫고 다시 시도하십시오.", 118, y + 8, 12, hex(0x3C4046), width: 320, wrap: .char)
    c.button("취소", 118, 148, 80, 28, hex(0xE1E2E6), ink); c.button("강제 추출", 236, 148, 96, 28, hex(0xE1E2E6), ink); c.button("다시 시도", 342, 148, 98, 28, hex(0x0A6CFF), .white)
}

func errSave(_ c: Canvas) {
    c.fill(hex(0x101114))
    c.window(16, 14, c.w - 32, c.h - 28, "3분기 보고서 — 편집됨", dark: true)
    c.text("3분기 보고서", 70, 84, 24, dInk, w: .bold)
    c.text("작성: 기획팀   최종 수정: 10월 14일", 70, 122, 12.5, dSub)
    c.text("신규 가입자는 전 분기보다 12% 늘었지만, 두 달 안에 떠나는 비율도 함께 올랐다.", 70, 152, 14, hex(0xC4C8CF), width: 760)
    c.text("다음 분기에는 첫 주 경험을 고치는 데 집중한다.", 70, 510, 14, hex(0xC4C8CF)); c.text("담당자 배정은 다음 회의에서 정한다.", 70, 534, 14, hex(0xC4C8CF))
    c.rect(250, 206, 400, 266, hex(0x2C2F37), r: 14, stroke: hex(0xFFFFFF, 0.16), shadow: 40)
    c.symbol("lock.fill", 450, 248, 34, hex(0xF2B84B))
    let y = c.text("문서를 저장할 수 없습니다.", 270, 284, 15, .white, w: .bold, align: .center, width: 360)
    c.text("‘3분기 보고서’ 파일을 수정할 권한이 없습니다. 사본으로 저장하거나 파일 소유자에게 문의하십시오.", 280, y + 6, 12.5, hex(0xC4C8CF), align: .center, width: 340)
    c.button("취소", 274, 412, 104, 32, hex(0x454953), .white, r: 8); c.button("사본으로 저장…", 390, 412, 236, 32, hex(0x3D7DFF), .white, r: 8)
}

func errCrash(_ c: Canvas) {
    c.fill(hex(0xE9EAEE))
    c.rect(18, 16, c.w - 36, c.h - 40, paper, r: 12, stroke: hex(0x000000, 0.1), shadow: 22)
    c.rect(42, 42, 52, 52, hex(0xF0A33A), r: 12); c.symbol("lightbulb.fill", 68, 68, 26, .white)
    var y = c.text("Lumen Editor quit unexpectedly.", 112, 40, 15, ink, w: .bold)
    y = c.text("Click Reopen to start the app again. Click Report to send the details below to the developer.", 112, y + 4, 12.5, sub, width: 380)
    c.rect(42, 124, c.w - 84, 138, hex(0xF5F6F8), r: 6, stroke: rule)
    y = 134
    for l in ["Process:         LumenEditor [48213]", "Exception Type:  EXC_BAD_ACCESS (SIGSEGV)", "Exception Codes: KERN_INVALID_ADDRESS at 0x10", "", "Thread 4 Crashed:: render-queue", "0   LumenCore    LayerTree.commit() + 212"] {
        if !l.isEmpty { c.text(l, 54, y, 11.5, hex(0x3C4046), f: .menlo) }; y += 19
    }
    c.button("Ignore", 42, 282, 86, 30, hex(0xE6E7EB), ink); c.button("Report…", 316, 282, 86, 30, hex(0xE6E7EB), ink); c.button("Reopen", 412, 282, 86, 30, hex(0x0A6CFF), .white)
}

func errPayment(_ c: Canvas) {
    c.fill(paper)
    c.text("주문서", 40, 26, 22, ink, w: .bold); c.text("배송지", 40, 76, 14, ink, w: .semibold); c.text("김도윤 · 서울시 마포구 가람로 12, 302호", 40, 100, 13, sub)
    c.rect(40, 440, 680, 76, hex(0xF7F8FA), r: 8); c.text("상품 2개", 60, 464, 14, ink); c.text("64,800원", 700, 462, 17, ink, w: .bold, align: .right)
    c.rect(0, 0, c.w, c.h, hex(0x000000, 0.48))
    c.rect(180, 138, 400, 290, paper, r: 16, shadow: 30)
    c.circle(380, 184, 24, hex(0xFDE8E8)); c.symbol("xmark", 380, 184, 20, hex(0xE02424), w: .bold)
    var y = c.text("결제하지 못했습니다", 380, 218, 20, ink, w: .bold, align: .center)
    y = c.text("카드사에서 응답이 없어 주문을 마치지 못했어요.\n금액은 빠져나가지 않았습니다.", 200, y + 4, 14, hex(0x4B5563), align: .center, width: 360)
    c.text("오류 코드 PG-4102 · 주문 번호 2611-88213", 380, y + 10, 12, hex(0x9CA3AF), align: .center)
    c.button("다른 카드로 결제", 204, 372, 170, 40, hex(0xF1F3F5), ink, r: 10, size: 14); c.button("다시 시도", 386, 372, 170, 40, hex(0xE02424), .white, r: 10, size: 14)
}
