import AppKit

func chatHead(_ c: Canvas, _ title: String, _ bg: NSColor, _ fg: NSColor, _ time: String, avatar a: NSColor? = nil) -> CGFloat {
    c.rect(0, 0, c.w, 56, bg)
    c.symbol("chevron.left", 20, 28, 15, fg, w: .semibold)
    var x: CGFloat = 40
    if let a = a { c.avatar(56, 28, 16, a); x = 82 }
    c.text(title, x, 16, 16, fg, w: .semibold); c.symbol("magnifyingglass", c.w - 56, 28, 14, fg); c.symbol("line.3.horizontal", c.w - 24, 28, 14, fg)
    c.text(time, c.w / 2, 66, 11, hex(0x7C828C), align: .center)
    return 92
}
func chatInput(_ c: Canvas, _ hint: String, _ bg: NSColor, _ tint: NSColor) {
    c.rect(0, c.h - 54, c.w, 54, bg); c.rect(48, c.h - 44, c.w - 104, 34, hex(0xF1F2F5), r: 17)
    c.symbol("plus", 26, c.h - 27, 16, hex(0x8A8F98)); c.text(hint, 64, c.h - 37, 13, hex(0x9AA0A8)); c.symbol("paperplane.fill", c.w - 28, c.h - 27, 15, tint)
}

func chatDinner(_ c: Canvas) {
    c.fill(hex(0xDCE9DF))
    var y = chatHead(c, "대학 동기들 5", hex(0xDCE9DF), hex(0x26352B), "2026년 12월 16일 수요일")
    let mine = hex(0x3F8F5F)
    let cols: [String: UInt32] = ["민재": 0x6C8EBF, "하린": 0xD98CA3, "태오": 0xB08B4F]
    let msgs: [(String?, String, String)] = [("민재", "다들 이번 주 금요일 시간 돼?", "오후 8:02"), ("하린", "나 7시 이후면 가능", "오후 8:03"), (nil, "그럼 7시 반에 강남역 11번 출구에서 보자", "오후 8:05"),
        ("민재", "삼겹살 어때 🐷", "오후 8:05"), ("하린", "좋아 ㅋㅋㅋ 지난번 그 집 맛있었어", "오후 8:06"), ("태오", "나는 야근이라 조금 늦을 듯 ㅠㅠ 먼저 먹고 있어", "오후 8:11"), (nil, "자리는 내가 잡아 둘게. 회비는 3만 원씩!", "오후 8:12"), ("하린", "👍👍", "오후 8:12")]
    for (who, s, t) in msgs {
        if let n = who {
            c.avatar(32, y + 18, 17, hex(cols[n]!)); c.text(n, 58, y - 2, 11.5, hex(0x4B5A50), w: .medium)
            y = c.bubble(s, y + 16, mine: false, bg: .white, fg: ink, left: 58, maxW: 230, time: t) + 12
        } else { y = c.bubble(s, y, mine: true, bg: mine, fg: .white, maxW: 240, time: t) + 12 }
    }
    chatInput(c, "메시지 입력", .white, mine)
}

func chatWork(_ c: Canvas) {
    c.fill(hex(0x1A1D21)); c.rect(0, 0, 230, c.h, hex(0x121418)); c.line(230, 0, 230, c.h, dRule)
    c.text("솔방울랩", 20, 18, 17, .white, w: .bold); c.symbol("square.and.pencil", 204, 30, 14, dSub)
    c.text("채널", 20, 60, 12, dSub, w: .medium)
    let ch = ["공지", "배포-알림", "디자인-리뷰", "고객-문의", "점심", "random"]
    for (i, n) in ch.enumerated() {
        let y = 84 + CGFloat(i) * 30
        if i == 1 { c.rect(10, y - 3, 210, 28, hex(0x2563A8), r: 6) }
        c.text("# " + n, 22, y, 14, i == 1 ? .white : hex(0xB6BBC4))
    }
    c.text("다이렉트 메시지", 20, 282, 12, dSub, w: .medium)
    for (i, n) in ["정유나", "한지호", "오세린"].enumerated() { let y = 306 + CGFloat(i) * 30; c.circle(30, y + 10, 4, i == 2 ? hex(0x5A606B) : hex(0x3BB273)); c.text(n, 44, y, 14, hex(0xB6BBC4)) }
    c.text("# 배포-알림", 254, 16, 16, .white, w: .bold); c.text("서비스 배포와 되돌리기 기록을 남기는 곳", 254, 40, 12, dSub); c.line(230, 66, c.w, 66, dRule)
    let msgs: [(String, String, String, UInt32, Bool)] = [
        ("deploy-bot", "14:02", "v2.14.0 배포를 시작합니다 (production)", 0x6D7ACF, true),
        ("한지호", "14:09", "결제 API 응답 시간이 5초까지 올라갔어요. 배포 멈춰 주세요 🚨", 0xC0713B, false),
        ("정유나", "14:10", "네, 롤백 시작했습니다. v2.13.6으로 되돌리는 중이에요", 0x3E9C8A, false),
        ("deploy-bot", "14:12", "Rollback finished in 94s. All health checks passed ✅", 0x6D7ACF, true),
        ("한지호", "14:31", "원인은 DB connection pool 설정이었어요. 최댓값이 10으로 들어가 있었네요. 100으로 고쳐서 다시 올리겠습니다.", 0xC0713B, false),
        ("정유나", "14:33", "회고 문서는 제가 내일 오전까지 올릴게요 🙏", 0x3E9C8A, false)]
    var y: CGFloat = 90
    for m in msgs {
        c.rect(254, y, 38, 38, hex(m.3), r: 8); c.symbol(m.4 ? "gearshape.fill" : "person.fill", 273, y + 19, 17, .white)
        c.text(m.0, 306, y - 3, 14.5, .white, w: .bold); let nx = 306 + c.width(m.0, 14.5, w: .bold) + 8
        if m.4 { c.rect(nx, y, 30, 15, hex(0x3A3F49), r: 3); c.text("APP", nx + 15, y, 9.5, dSub, w: .semibold, align: .center); c.text(m.1, nx + 38, y, 11.5, dSub) } else { c.text(m.1, nx, y, 11.5, dSub) }
        y = c.text(m.2, 306, y + 19, 14.5, hex(0xD5D8DD), width: 740) + 26
    }
    c.rect(254, c.h - 74, c.w - 278, 52, hex(0x22262C), r: 8, stroke: hex(0x4A505B)); c.text("#배포-알림에 메시지 보내기", 270, c.h - 58, 13.5, hex(0x7D838E))
}

func chatLandlord(_ c: Canvas) {
    c.fill(.white)
    c.rect(0, 0, c.w, 74, hex(0xF7F7F8)); c.symbol("chevron.left", 22, 38, 17, hex(0x0A6CFF), w: .semibold)
    c.avatar(c.w / 2, 26, 16, hex(0x8E8E93)); c.text("Building Manager", c.w / 2, 46, 12.5, ink, align: .center); c.line(0, 74, c.w, 74, rule)
    c.text("Mon, Nov 9 at 7:48 AM", c.w / 2, 88, 11, sub, align: .center)
    var y: CGFloat = 114
    let me = hex(0x0A6CFF), them = hex(0xE9E9EB)
    let m: [(Bool, String)] = [(true, "Hi, the kitchen sink has been leaking since last night."), (true, "Water is dripping from the pipe under the cabinet."), (false, "Sorry about that! I can send a plumber tomorrow morning."),
        (false, "What time works for you?"), (true, "Anytime before noon. I work from home on Tuesdays."), (false, "Great, he will be there between 9 and 11. Please put a bucket under it for now 🪣"), (true, "Will do, thanks a lot!")]
    for (mine, s) in m { y = c.bubble(s, y, mine: mine, bg: mine ? me : them, fg: mine ? .white : ink, size: 15, maxW: 290) + 9 }
    c.text("Delivered", c.w - 20, y - 4, 10.5, sub, align: .right)
    c.rect(16, c.h - 46, c.w - 32, 34, .white, r: 17, stroke: hex(0xD0D2D7)); c.text("Text message", 32, c.h - 39, 13.5, hex(0xA0A4AB)); c.symbol("mic.fill", c.w - 34, c.h - 29, 13, sub)
}

func chatMom(_ c: Canvas) {
    c.fill(hex(0xEFE9F7))
    var y = chatHead(c, "엄마 ❤️", hex(0xEFE9F7), hex(0x3B2E50), "12월 3일 목요일", avatar: hex(0xE59BB3))
    let mine = hex(0x7B5BB5)
    let m: [(Bool, String, String)] = [(false, "김치 담가서 오늘 부쳤다", "오전 11:20"), (false, "내일쯤 도착할 거야. 오면 바로 냉장고에 넣어라", "오전 11:21"), (true, "헉 벌써요? 감사해요 엄마", "오전 11:34"), (false, "파김치도 조금 넣었어", "오전 11:35"),
        (false, "밥은 잘 챙겨 먹고 다니지?", "오전 11:35"), (true, "네 요즘은 집에서 해 먹어요 😊", "오전 11:41"), (false, "설에는 언제 내려오니", "오전 11:42"), (true, "표 예매하고 말씀드릴게요", "오전 11:44")]
    for (me, s, t) in m { y = c.bubble(s, y, mine: me, bg: me ? mine : .white, fg: me ? .white : ink, size: 15, maxW: 260, time: t) + 11 }
    chatInput(c, "메시지 입력", .white, mine)
}

func chatMarket(_ c: Canvas) {
    c.fill(.white)
    c.rect(0, 0, c.w, 54, .white); c.symbol("chevron.left", 20, 27, 15, ink); c.text("별밤지기", c.w / 2, 15, 16, ink, w: .bold, align: .center); c.line(0, 54, c.w, 54, rule)
    c.rect(16, 66, 58, 58, hex(0xDDE4EA), r: 8); c.rect(27, 79, 36, 23, hex(0x37475A), r: 2); c.rect(42, 102, 6, 7, hex(0x37475A)); c.rect(35, 109, 20, 3, hex(0x37475A))
    c.text("27인치 모니터 (1년 사용)", 88, 70, 14, ink, w: .medium); c.text("85,000원", 88, 94, 15, ink, w: .bold); c.button("판매 중", c.w - 82, 80, 64, 28, hex(0xE9F7EF), hex(0x1E8E4E), r: 14, size: 12)
    c.line(0, 136, c.w, 136, rule)
    var y: CGFloat = 154
    let me = hex(0xFF7A2F), them = hex(0xF1F2F4)
    let m: [(Bool, String, String)] = [(false, "안녕하세요, 모니터 아직 있나요?", "오후 3:12"), (true, "네 있습니다", "오후 3:15"), (false, "혹시 5천 원만 깎아 주실 수 있을까요? 🙏", "오후 3:16"), (true, "그럼 8만 원에 드릴게요. 직접 가지러 오시는 조건이에요", "오후 3:20"),
        (false, "좋아요! 토요일 오후 2시에 시청역 3번 출구 괜찮으세요?", "오후 3:22"), (true, "네 그때 뵙겠습니다. 케이블도 같이 드릴게요", "오후 3:24"), (false, "감사합니다 😄", "오후 3:24")]
    for (mine, s, t) in m { y = c.bubble(s, y, mine: mine, bg: mine ? me : them, fg: mine ? .white : ink, size: 14.5, maxW: 250, time: t, wrap: .char) + 12 }
    chatInput(c, "메시지를 입력하세요", .white, me)
}

// MARK: code

let swiftKW: Set<String> = ["import", "final", "class", "private", "var", "let", "func", "for", "async", "throws", "if", "return", "try", "await", "guard", "else", "throw", "in", "struct", "enum", "case"]
let pyKW: Set<String> = ["import", "from", "def", "with", "as", "for", "in", "if", "continue", "return", "lambda", "open", "not", "None"]
let sqlKW: Set<String> = ["SELECT", "FROM", "AS", "LEFT", "JOIN", "ON", "WHERE", "GROUP", "BY", "HAVING", "ORDER", "MAX", "DATE", "LIMIT"]
let tsKW: Set<String> = ["export", "async", "function", "let", "const", "for", "try", "return", "await", "catch", "throw", "new", "unknown", "number"]

func codeSwift(_ c: Canvas) {
    let t = CodeTheme.dark
    c.fill(t.bg); c.window(0, 0, c.w, c.h, "ThumbnailCache.swift — ShotFinder", dark: true, bg: t.bg, shadow: 0)
    c.rect(0, 39, 206, c.h - 39, hex(0x181A20)); c.text("ShotFinder", 18, 52, 12, dSub, w: .semibold)
    for (i, n) in ["Sources", "HotKey.swift", "SearchField.swift", "ThumbnailCache.swift", "Watcher.swift", "Tests", "Package.swift"].enumerated() {
        let y = 80 + CGFloat(i) * 27, folder = i == 0 || i == 5
        if i == 3 { c.rect(8, y - 4, 190, 26, hex(0x33405A), r: 5) }
        c.symbol(folder ? "folder.fill" : "doc.text", 30, y + 9, 11, folder ? hex(0x6FB3F2) : hex(0xF08050)); c.text(n, 46, y, 12.5, i == 3 ? .white : hex(0xB4B9C2))
    }
    c.code("""
    import AppKit

    /// 썸네일을 메모리에 보관하고, 없으면 디스크에서 읽어 온다.
    final class ThumbnailCache {
        private var storage: [URL: NSImage] = [:]
        private let limit = 200  // 이 개수를 넘으면 오래된 것부터 버린다

        func image(for url: URL) async throws -> NSImage {
            if let hit = storage[url] { return hit }
            let data = try await readFromDisk(url)
            guard let image = NSImage(data: data) else {
                throw CacheError.brokenFile  // 깨진 그림이면 호출한 쪽에 알린다
            }
            evictIfNeeded()
            storage[url] = image
            return image
        }

        /// 창이 닫히면 전부 비운다.
        func removeAll() { storage.removeAll() }
    }
    """, 262, 54, 13, t, keywords: swiftKW)
    c.rect(0, c.h - 26, c.w, 26, hex(0x2A5DB0)); c.text("main", 16, c.h - 22, 11.5, .white); c.text("Ln 12, Col 41    UTF-8    Swift", c.w - 16, c.h - 22, 11.5, .white, align: .right)
}

func codePython(_ c: Canvas) {
    let t = CodeTheme.light
    c.fill(t.bg)
    c.rect(0, 0, c.w, 36, hex(0xF3F4F6)); c.rect(0, 0, 178, 36, .white); c.text("clean_orders.py", 24, 9, 12.5, ink); c.text("orders.csv", 202, 9, 12.5, sub); c.line(0, 36, c.w, 36, rule)
    c.code("""
    import csv
    from datetime import datetime

    # 중복된 주문을 지우고 날짜 순서로 정렬한다
    def clean_orders(path):
        seen = set()
        rows = []
        with open(path, encoding="utf-8-sig") as f:
            for row in csv.DictReader(f):
                if row["주문번호"] in seen:
                    continue
                seen.add(row["주문번호"])
                # 금액에 섞인 쉼표를 없앤다
                row["금액"] = int(row["금액"].replace(",", ""))
                rows.append(row)
        return sorted(rows, key=lambda r: datetime.fromisoformat(r["일시"]))

    result = clean_orders("orders.csv")
    print(f"{len(result)}건 남음")
    """, 62, 52, 14, t, comment: "#", keywords: pyKW)
}

func codeSQL(_ c: Canvas) {
    let t = CodeTheme.solar
    c.fill(t.bg)
    c.rect(0, 0, c.w, 38, hex(0x07212A)); c.symbol("cylinder.split.1x2.fill", 24, 19, 13, t.type); c.text("members.sql", 42, 10, 13, t.fg); c.button("▶ 실행", c.w - 88, 7, 72, 24, hex(0x1F8A70), .white, size: 12)
    let y = c.code("""
    -- 최근 90일 동안 한 번도 접속하지 않은 회원
    SELECT u.id, u.nickname, MAX(s.started_at) AS last_seen
    FROM users AS u
    LEFT JOIN sessions AS s ON s.user_id = u.id
    WHERE u.status = 'active'
    GROUP BY u.id, u.nickname
    HAVING MAX(s.started_at) < DATE('now', '-90 days')
    ORDER BY last_seen
    LIMIT 100;
    """, 60, 54, 15, t, comment: "--", keywords: sqlKW)
    c.rect(0, y + 16, c.w, c.h - y - 16, hex(0x07212A)); c.text("결과  6행 · 48ms", 20, y + 26, 12, hex(0x8FA6AB))
    let rows = [["id", "nickname", "last_seen"], ["1042", "새벽달", "2026-07-30 22:14:05"], ["1187", "콩나물국", "2026-08-02 08:51:40"], ["1311", "night_owl", "2026-08-19 19:03:27"], ["1520", "봄동", "2026-09-01 12:40:11"], ["1766", "느린거북", "2026-09-05 07:22:58"], ["1903", "mint", "2026-09-11 23:59:02"]]
    c.table(20, y + 54, [120, 260, 320], rows, rowH: 30, size: 13, fg: t.fg, head: hex(0x8FA6AB), grid: hex(0x1B3D47), f: .menlo)
}

func codeTS(_ c: Canvas) {
    let t = CodeTheme.dark
    c.fill(hex(0x282A36)); var th = t; th.bg = hex(0x282A36); th.kw = hex(0xFF79C6); th.str = hex(0xF1FA8C); th.com = hex(0x8290BD); th.type = hex(0x8BE9FD); th.num = hex(0xBD93F9)
    c.code("""
    // Retry a request, waiting longer after every failed attempt.
    export async function withRetry<T>(
      run: () => Promise<T>,
      { attempts = 5, baseDelay = 200 }: RetryOptions = {},
    ): Promise<T> {
      let lastError: unknown;
      for (let i = 0; i < attempts; i++) {
        try {
          return await run();
        } catch (error) {
          lastError = error;
          const jitter = Math.random() * 100;
          await sleep(baseDelay * 2 ** i + jitter);
        }
      }
      throw lastError;
    }
    """, 28, 24, 15, th, keywords: tsKW, from: nil)
}

func codeDiff(_ c: Canvas) {
    c.fill(.white)
    c.text("Increase upload timeout", 32, 22, 22, ink, w: .semibold); c.text("#482", 32 + c.width("Increase upload timeout", 22, w: .semibold) + 10, 22, 22, hex(0x9AA1AB))
    c.button("Open", 32, 62, 64, 26, hex(0x1F883D), .white, r: 13, size: 12.5); c.text("mira-dev wants to merge 1 commit into main", 108, 65, 13.5, sub)
    c.line(0, 104, c.w, 104, rule); c.text("Files changed 1", 32, 114, 13, ink, w: .medium)
    c.rect(32, 146, c.w - 64, 402, nil, r: 6, stroke: hex(0xD0D7DE)); c.rect(33, 147, c.w - 66, 36, hex(0xF6F8FA)); c.text("src/upload/client.ts", 50, 155, 13, ink, f: .menlo); c.text("+2 −2", c.w - 52, 155, 12.5, sub, f: .menlo, align: .right)
    let lines: [(String, String, Int)] = [(" ", "import { readChunk } from \"./chunk\";", 0), ("-", "const UPLOAD_TIMEOUT = 3_000;", -1), ("+", "const UPLOAD_TIMEOUT = 30_000;", 1), (" ", "", 0), (" ", "export async function upload(file: File) {", 0),
        ("-", "  return fetch(url, { signal: AbortSignal.timeout(3000) });", -1), ("+", "  return fetch(url, { signal: AbortSignal.timeout(UPLOAD_TIMEOUT) });", 1), (" ", "}", 0)]
    var y: CGFloat = 184
    for l in lines {
        if l.2 != 0 { c.rect(33, y, c.w - 66, 24, l.2 > 0 ? hex(0xDAFBE1) : hex(0xFFEBE9)) }
        if l.2 != 0 { c.text(l.0, 50, y + 2, 13, l.2 > 0 ? hex(0x1A7F37) : hex(0xCF222E), f: .menlo) }
        if !l.1.isEmpty { c.spans(colour(l.1, .light, comment: "//", keywords: tsKW), 70, y, 13, f: .menlo, lh: 1.8) }
        y += 24
    }
    c.rect(60, y + 14, c.w - 124, 128, .white, r: 8, stroke: hex(0xD0D7DE)); c.avatar(84, y + 38, 12, hex(0x9B6DD7)); c.text("noah-k", 104, y + 28, 13.5, ink, w: .semibold); c.text("2 hours ago", 160, y + 29, 12.5, sub)
    c.text("Thirty seconds feels long on a phone. Could we show a progress bar instead of only waiting?", 78, y + 56, 14, ink)
    c.rect(78, y + 88, 560, 34, .white, r: 6, stroke: hex(0xD0D7DE)); c.text("Reply…", 92, y + 95, 13, sub); c.button("Resolve conversation", 660, y + 88, 160, 34, hex(0xF6F8FA), ink, size: 12.5, stroke: hex(0xD0D7DE))
}

// MARK: terminal

func term(_ c: Canvas, _ bg: NSColor, _ title: String, dark: Bool) -> CGFloat { c.fill(bg); c.window(0, 0, c.w, c.h, title, dark: dark, bg: bg, shadow: 0, barH: 32); return 44 }

func termBuild(_ c: Canvas) {
    var y = term(c, hex(0x171717), "shot-search — zsh — 104×30", dark: true)
    let g = hex(0xD4D4D4), red = hex(0xFF6B68), dim = hex(0x8A8A8A), cy = hex(0x5CC8E8)
    let rows: [[(String, NSColor)]] = [[("% ", hex(0x7EC16E)), ("swift build", g)], [("Building for debugging...", g)], [("[12/48] Compiling SearchIndex Tokenizer.swift", g)],
        [("Sources/SearchIndex/Tokenizer.swift:57:21: ", g), ("error: ", red), ("cannot find 'normalizer' in scope", g)], [("55 |     func tokens(in text: String) -> [Substring] {", dim)], [("56 |         let folded = text.lowercased()", dim)],
        [("57 |         let clean = normalizer.apply(folded)", cy)], [("   |                     `- error: cannot find 'normalizer' in scope", red)], [("58 |         return clean.split(separator: \" \")", dim)], [("59 |     }", dim)],
        [("[31/48] Emitting module SearchIndex", g)], [("[32/48] Compiling SearchIndex Ranker.swift", g)], [("error: ", red), ("emit-module command failed with exit code 1", g)], [("Build failed after 6.4 seconds", red)], [("% ", hex(0x7EC16E)), ("▊", g)]]
    for r in rows { y = c.spans(r, 14, y, 13, f: .menlo, lh: 1.55) }
}

func termGit(_ c: Canvas) {
    var y = term(c, hex(0x2D2A2E), "shop-web — git", dark: true)
    let g = hex(0xE8E6E3), yl = hex(0xFFD866), pr = hex(0x78DCE8), red = hex(0xFF6188), mg = hex(0xAB9DF2)
    let rows: [[(String, NSColor)]] = [[("~/shop-web ", pr), ("(feature/cart) ", mg), ("$ git pull origin main", g)], [("Auto-merging src/cart/total.ts", g)], [("CONFLICT (content): Merge conflict in src/cart/total.ts", red)], [("Automatic merge failed; fix conflicts and then commit the result.", g)], [("", g)],
        [("~/shop-web ", pr), ("(feature/cart|MERGING) ", mg), ("$ git log --oneline -6", g)], [("a91f3c2 ", yl), ("장바구니 합계가 음수로 나오던 문제 수정", g)], [("5d0e7b8 ", yl), ("쿠폰 중복 적용 막기", g)], [("c3372fe ", yl), ("모바일에서 수량 버튼이 잘리던 것 고침", g)],
        [("09bb1da ", yl), ("상품 목록 무한 스크롤 추가", g)], [("7e4a610 ", yl), ("의존성 정리", g)], [("1f8820d ", yl), ("첫 커밋", g)], [("", g)], [("~/shop-web ", pr), ("(feature/cart|MERGING) ", mg), ("$ ", g)]]
    for r in rows { if r[0].0.isEmpty { y += 22 } else { y = c.spans(r, 16, y, 14, f: .menlo, lh: 1.6) } }
}

func termServer(_ c: Canvas) {
    c.fill(hex(0x050805))
    let g = hex(0x58D68D), w = hex(0xF4D03F), e = hex(0xFF5C5C)
    let rows: [(String, NSColor)] = [("$ tail -f /var/log/orders-api.log", hex(0xDDDDDD)), ("2026-11-03 02:14:07 INFO  [api-2] GET /v1/orders 200 41ms", g), ("2026-11-03 02:14:09 WARN  [db] 연결 대기 시간이 3초를 넘었습니다", w), ("2026-11-03 02:14:12 ERROR [db] 데이터베이스 연결 실패: connection timed out", e),
        ("2026-11-03 02:14:12 INFO  [db] 재시도 1/5 (1초 후)", g), ("2026-11-03 02:14:14 ERROR [db] 데이터베이스 연결 실패: connection timed out", e), ("2026-11-03 02:14:14 INFO  [db] 재시도 2/5 (2초 후)", g), ("2026-11-03 02:14:17 ERROR [api-2] POST /v1/orders 503 5002ms", e),
        ("2026-11-03 02:14:18 ERROR [db] 데이터베이스 연결 실패: too many clients", e), ("2026-11-03 02:14:18 INFO  [db] 재시도 3/5 (4초 후)", g), ("2026-11-03 02:14:23 INFO  [db] 예비 서버로 전환했습니다 (db-replica-1)", g), ("2026-11-03 02:14:24 INFO  [api-2] GET /v1/orders 200 63ms", g), ("2026-11-03 02:14:24 INFO  [alert] 당직자에게 호출을 보냈습니다", g)]
    var y: CGFloat = 16
    for r in rows { y = c.spans([(r.0, r.1)], 16, y, 14, f: .menlo, lh: 1.75) }
}

func termDisk(_ c: Canvas) {
    var y = term(c, hex(0xFDF6E3), "render-box — bash", dark: false)
    let g = hex(0x43585F), r = hex(0xC4312B), b = hex(0x2670A9)
    let rows: [(String, NSColor)] = [("$ df -h", b), ("Filesystem      Size   Used  Avail Capacity  Mounted on", g), ("/dev/disk3s1   460Gi  451Gi  1.2Gi   100%    /", r), ("/dev/disk3s5   460Gi  8.4Gi  1.2Gi    88%    /System/Volumes/VM", g), ("/dev/disk5s2   1.8Ti  1.1Ti  702Gi    62%    /Volumes/Archive", g), ("", g),
        ("$ cp /Volumes/Archive/scene_0421.exr renders/", b), ("cp: renders/scene_0421.exr: No space left on device", r), ("$ du -sh Library/Caches renders node_modules", b), (" 38G    Library/Caches", g), ("212G    renders", g), ("6.1G    node_modules", g), ("$ ", b)]
    for l in rows { if l.0.isEmpty { y += 18 } else { y = c.spans([l], 16, y, 13.5, f: .menlo, lh: 1.6) } }
}
