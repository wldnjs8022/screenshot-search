import AppKit
import Observation
import ShotCore

/// 검색창의 상태. 화면은 이것만 보고 그린다.
@Observable @MainActor final class SearchModel {
    var query = "" { didSet { if query != oldValue { restart() } } }
    /// 마지막으로 받은 답과 그때의 검색어. 결과가 없다고 말하기 전에, 지금 검색어의 답인지 확인하는 데 쓴다.
    private(set) var answer = SearchResults()
    private(set) var answered: String?
    /// 일부 단어만 맞는 것은 대부분 찾던 것이 아니다. 보겠다고 할 때만 목록에 넣는다.
    private(set) var showsSomeWords = false
    private(set) var selection: SearchResult.ID?
    /// 미리보기에서 마우스가 올라가 있는 줄.
    private(set) var pointedLine: Int?
    private(set) var problem: String? { didSet { if let problem { announce(problem) } } }
    private(set) var status = Indexer.Status()
    /// 새로 찾거나 창을 새로 열 때마다 늘어난다. 그때마다 목록을 처음부터 다시 그린다.
    private(set) var round = 0
    let images = ImageStore()

    @ObservationIgnored var opened: () -> Void = {}
    @ObservationIgnored var close: () -> Void = {}
    @ObservationIgnored var showSettings: () -> Void = {}
    @ObservationIgnored var copied: () -> Void = {}
    /// VoiceOver가 읽을 말. 키보드 초점은 늘 입력 칸에 있어서, 알리지 않으면 결과가 왔는지 무엇을 골랐는지 들을 수 없다.
    @ObservationIgnored var announce: (String) -> Void = { _ in }
    @ObservationIgnored var isVisible = false { didSet { if !isVisible { afterAnswer = nil } } }
    @ObservationIgnored private let library: Library
    @ObservationIgnored private var limit = page
    @ObservationIgnored private var choseByHand = false
    @ObservationIgnored private var searching: Task<Void, Never>?
    @ObservationIgnored private var refreshing: Task<Void, Never>?
    /// 마지막으로 검색한 뒤에 이미지가 늘거나 줄었다.
    @ObservationIgnored private var isOutdated = false
    /// 검색을 새로 시작했고 아직 첫 답이 오지 않았다.
    @ObservationIgnored private var isFresh = false
    @ObservationIgnored private var afterAnswer: (() -> Void)?

    private static let page = 60

    init(library: Library) { self.library = library }

    /// 일부 단어만 맞는 것이 있는데 아직 보여주지 않았다.
    var hidesSomeWords: Bool { answer.kind == .someWords && !showsSomeWords && !answer.results.isEmpty }
    var results: [SearchResult] { hidesSomeWords ? [] : answer.results }
    var selected: SearchResult? { results.first { $0.id == selection } }
    /// 검색어 없이 최근 것을 보여주는 중이다.
    var showsRecent: Bool { answered?.allSatisfy(\.isWhitespace) ?? false }

    // MARK: 검색

    /// 검색어가 바뀌었거나 창을 새로 열었을 때.
    func restart() {
        limit = Self.page
        choseByHand = false
        showsSomeWords = false
        afterAnswer = nil
        isFresh = true
        search()
    }

    /// 지금 검색어의 답이 온 뒤에 한다. 빨리 치고 바로 Return을 누르면 아직 앞 검색어의 결과가 보이고 있어서, 엉뚱한 것을 열게 된다.
    func whenAnswered(_ action: @escaping () -> Void) {
        if isFresh { afterAnswer = action } else { action() }
    }

    /// 치는 동안에는 빠른 검색만 하고, 못 찾았으면 잠깐 멈췄을 때 오타를 고쳐 본다.
    private func search() {
        searching?.cancel()
        isOutdated = false
        let (query, limit) = (query, limit)
        searching = Task {
            do {
                var found = try await library.search(query, correctingTypos: false, limit: limit)
                if found.results.isEmpty {
                    try await Task.sleep(for: .milliseconds(250))
                    found = try await library.search(query, limit: limit)
                }
                try Task.checkCancellation()
                show(found, for: query)
            } catch is CancellationError {
            } catch {
                // 앞 검색어의 결과를 남겨 두면 지금 것으로 알고 열게 된다.
                (answer, answered, afterAnswer, isFresh) = (SearchResults(), nil, nil, false)
                select(nil)
                problem = "검색하지 못했습니다. \(error.localizedDescription)"
            }
        }
    }

    private func show(_ found: SearchResults, for query: String) {
        let isSame = answered == query
        answer = found
        answered = query
        // 이미지를 읽는 동안에는 1초마다 여기로 온다. 그때마다 지우면 방금 띄운 말을 읽을 틈이 없다.
        if isFresh || !isSame { problem = nil }
        // 같은 검색을 새로 고친 것이면 고른 것을 그대로 둔다. 다만 최근 목록에서 아직 고르지 않았으면, 방금 찍은 것을 고른다.
        let keeps = isSame && (choseByHand || !showsRecent) && results.contains { $0.id == selection }
        select(keeps ? selection : results.first?.id)
        if isFresh {
            isFresh = false
            round += 1
            announceResults()
        }
        if let action = afterAnswer { afterAnswer = nil; action() }
    }

    /// 목록 끝까지 내려왔다.
    func showMore() {
        guard results.count == limit else { return }
        limit += Self.page
        search()
    }

    func showSomeWords() {
        showsSomeWords = true
        select(results.first?.id)
        announceResults()
    }

    /// 새 이미지를 읽었을 때 부른다. 창이 떠 있으면 결과도 새로 고친다. 자주 불려도 1초에 한 번만 하되, 마지막 소식은 놓치지 않는다.
    func update(_ status: Indexer.Status) {
        if status.changes != self.status.changes || status.counts != self.status.counts { isOutdated = true }
        self.status = status
        guard refreshing == nil else { return }
        refreshing = Task {
            while isOutdated, isVisible {
                search()
                try? await Task.sleep(for: .seconds(1))
            }
            refreshing = nil
        }
    }

    // MARK: 고르기

    private func select(_ id: SearchResult.ID?) {
        if id != selection { problem = nil }
        selection = id
        pointedLine = nil
        if let shot = selected?.shot { images.showPreview(of: shot) } else { images.clearPreview() }
    }

    func choose(_ id: SearchResult.ID) {
        choseByHand = true
        select(id)
        if let spoken { announce(spoken) }
    }

    /// 고른 것을 말로 옮긴 것.
    private var spoken: String? { selected.map { "\(String(Excerpt.text(of: $0).characters)), \(TakenDate.text($0.shot.taken))" } }

    /// Return을 누르면 무엇이 열리는지 알 수 있게, 몇 장인지와 함께 고른 것까지 읽어 준다.
    private func announceResults() {
        let count = results.count.formatted() + (results.count < limit ? "장" : "장 이상")
        announce((results.isEmpty ? reasons : [notice, count, spoken].compactMap(\.self)).joined(separator: ". "))
    }

    func move(by step: Int) {
        if hidesSomeWords { return showSomeWords() }
        guard !results.isEmpty else { return }
        let place = results.firstIndex { $0.id == selection } ?? -1
        choose(results[min(max(place + step, 0), results.count - 1)].id)
    }

    /// Return. 보여줄 것이 남아 있으면 먼저 보여준다.
    func submit() { whenAnswered { [self] in if hidesSomeWords { showSomeWords() } else { openSelected() } } }

    /// Esc. 검색어가 있으면 비우고, 없으면 닫는다.
    func clearOrClose() { if query.isEmpty { close() } else { query = "" } }

    // MARK: 고른 것으로 하는 일

    func openSelected() {
        guard let url = existing() else { return }
        close()
        NSWorkspace.shared.open(url)
    }

    func revealSelected() {
        guard let url = existing() else { return }
        close()
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    /// 문서나 대화창은 이미지를, Finder는 파일을 받는다. 어디에 붙여도 되게 둘 다 넣는다.
    func copyImage(to pasteboard: NSPasteboard = .general) {
        guard let url = existing() else { return }
        guard let data = try? Data(contentsOf: url), let png = Self.png(data, isPNG: url.pathExtension.lowercased() == "png") else {
            problem = CloudFile.isAt(url) ? "iCloud에만 있는 파일입니다. 열면 내려받습니다." : "이미지를 읽지 못했습니다."
            return
        }
        let item = NSPasteboardItem()
        item.setData(png, forType: .png)
        item.setString(url.absoluteString, forType: .fileURL)
        finishCopying([item], to: pasteboard)
    }

    private static func png(_ data: Data, isPNG: Bool) -> Data? {
        isPNG ? data : NSBitmapImageRep(data: data)?.representation(using: .png, properties: [:])
    }

    func copyText(to pasteboard: NSPasteboard = .general) {
        guard let lines = selected?.shot.lines, !lines.isEmpty else { return }
        finishCopying([lines.map(\.text).joined(separator: "\n") as NSString], to: pasteboard)
    }

    /// 미리보기에서 누른 줄만 복사한다. 위치는 이미지의 픽셀이다.
    func copyLine(at point: CGPoint, to pasteboard: NSPasteboard = .general) {
        guard let shot = selected?.shot, let line = Self.line(at: point, in: shot) else { return }
        finishCopying([shot.lines[line].text as NSString], to: pasteboard)
    }

    func pointer(at point: CGPoint?) {
        let line = point.flatMap { point in selected.flatMap { Self.line(at: point, in: $0.shot) } }
        if line != pointedLine { pointedLine = line }
    }

    private static func line(at point: CGPoint, in shot: Shot) -> Int? {
        shot.lines.firstIndex { CGRect(x: $0.box.x, y: $0.box.y, width: $0.box.width, height: $0.box.height).insetBy(dx: -4, dy: -3).contains(point) }
    }

    private func finishCopying(_ contents: [any NSPasteboardWriting], to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        pasteboard.writeObjects(contents)
        close()
        copied()
    }

    private func existing() -> URL? {
        guard let url = selected?.shot.url else { return nil }
        if FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) { return url }
        problem = "파일이 없습니다. 지웠거나 옮긴 것 같습니다."
        return nil
    }

    // MARK: 화면에 쓰는 말

    /// 결과 위에 보여주는 말. 친 것과 다르게 찾았으면 꼭 알린다.
    var notice: String? {
        if let problem { return problem }
        guard !results.isEmpty, let answered else { return nil }
        let reading = answer.reading ?? ""
        return switch answer.kind {
        case .asTyped: nil
        case .otherLayout: "한/영 자판을 바꿔 ‘\(reading)’\(Particle.로(reading)) 찾았습니다"
        case .corrected: "‘\(answered)’ 대신 ‘\(reading)’\(Particle.로(reading)) 찾았습니다"
        case .someWords: "일부 단어만 맞는 것입니다"
        }
    }

    /// 보여줄 것이 없는 까닭.
    var reasons: [String] {
        guard let answered, answered == query, results.isEmpty else { return [] }
        var reasons: [String] = []
        if let last = answer.missing.last {
            reasons.append(answer.missing.map { "‘\($0)’" }.joined(separator: ", ") + "\(Particle.이(last)) 적힌 스크린샷은 없습니다")
        } else {
            reasons.append(hidesSomeWords ? "모든 단어가 함께 있는 스크린샷은 없습니다" : "찾은 것이 없습니다")
        }
        if status.counts.waiting > 0 { reasons.append("아직 읽지 않은 \(status.counts.waiting.formatted())장은 빠져 있습니다") }
        else if status.counts.onlyInCloud > 0 { reasons.append("iCloud에만 있어서 읽지 못한 \(status.counts.onlyInCloud.formatted())장은 빠져 있습니다") }
        else if !hidesSomeWords { reasons.append("화면에 적힌 글자로만 찾습니다") }
        return reasons
    }

    var statusLine: String {
        let counts = status.counts
        switch status.trouble {
        case .reader: return "글자 읽기를 시작할 수 없습니다. 앱을 다시 켜 주세요."
        case .library(let message): return "읽은 글자를 저장할 수 없습니다. \(message)"
        case nil: break
        }
        if !status.unreachable.isEmpty { return "스크린샷 폴더를 열 수 없습니다" }
        if counts.waiting == 0 { return counts.total == 0 ? "아직 읽은 스크린샷이 없습니다" : "스크린샷 \(counts.read.formatted())장" }
        // iCloud에만 있는 것은 끝까지 읽지 않는다.
        let progress = "\((counts.total - counts.onlyInCloud).formatted())장 중 \(counts.read.formatted())장 읽음"
        guard let seconds = status.secondsPerImage else { return progress }
        let minutes = Int((seconds * Double(counts.waiting) / 60).rounded(.up))
        return progress + (minutes > 1 ? ", 약 \(minutes.formatted())분 남음" : ", 1분 안에 끝남")
    }
}

/// 앞말에 맞는 조사.
enum Particle {
    /// ‘환율’로, ‘요금’으로, ‘wifi’(으)로
    static func 로(_ word: String) -> String {
        switch final(word) {
        case nil: "(으)로"
        case 0, 8: "로"
        default: "으로"
        }
    }

    /// ‘환율’이, ‘지도’가, ‘wifi’이(가)
    static func 이(_ word: String) -> String {
        switch final(word) {
        case nil: "이(가)"
        case 0: "가"
        default: "이"
        }
    }

    /// 마지막 글자의 받침 번호. 없으면 0, 한글이 아니면 nil.
    private static func final(_ word: String) -> UInt32? {
        guard let last = word.unicodeScalars.last, (0xAC00...0xD7A3).contains(last.value) else { return nil }
        return (last.value - 0xAC00) % 28
    }
}
