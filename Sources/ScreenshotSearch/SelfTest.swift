import AppKit
import Carbon.HIToolbox
import ShotCore
import SwiftUI

/// 창을 띄우지 않고 앱을 확인한다. 단축키, 한글 조합, ⌘ 단축키, 복사를 실제 부품으로 돌려 보고 화면을 PNG로 남긴다.
///
///     ScreenshotSearch --self-test <평가 폴더> <그림을 둘 폴더>
@MainActor enum SelfTest {
    private static var failures = 0

    static func run(_ arguments: [String]) -> Int32 {
        guard arguments.count == 3 else { print("사용법: --self-test <평가 폴더> <그림을 둘 폴더>"); return 2 }
        NSApp.setActivationPolicy(.prohibited)
        let output = URL(filePath: arguments[2], directoryHint: .isDirectory)
        var library: Library?
        Task { library = try? await Evaluation(folder: URL(filePath: arguments[1], directoryHint: .isDirectory)).libraryFromStoredText() }
        guard wait(until: { library != nil }), let library else { print("평가 자료를 읽지 못했습니다"); return 2 }

        hotKey()
        let model = SearchModel(library: library)
        let panel = SearchPanel(model: model)
        Task {
            var status = Indexer.Status()
            if let counts = try? await library.counts() { status.counts = counts }
            model.update(status)
        }
        composing(model, panel)
        commands(model, panel)
        hurrying(model, panel)
        arriving()
        pictures(model, panel, output)
        settingsWindow(output)

        check("창을 띄우지 않았다", NSApp.windows.allSatisfy { !$0.isVisible } && !NSApp.isActive)
        print(failures == 0 ? "모두 통과" : "실패 \(failures)개")
        return failures == 0 ? 0 : 1
    }

    private static func check(_ name: String, _ passed: Bool, _ detail: @autoclosure () -> String = "") {
        if !passed { failures += 1 }
        print(passed ? "  통과  \(name)" : "  실패  \(name)  \(detail())")
    }

    private static func wait(until condition: () -> Bool) -> Bool {
        for _ in 0..<500 { if condition() { return true }; spin(0.01) }
        return condition()
    }

    private static func spin(_ seconds: TimeInterval) { RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds)) }

    // MARK: 단축키

    private static func hotKey() {
        var presses = 0
        let key = HotKey(.controlShiftCommandF) { presses += 1 }
        check("단축키를 등록한다", key != nil)
        // 키를 누르는 대신, 눌렀을 때 오는 것과 같은 사건을 보낸다.
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), GetCurrentEventTime(), 0, &event)
        SendEventToEventTarget(event, GetEventDispatcherTarget())
        check("단축키를 누르면 알려준다", presses == 1)
    }

    // MARK: 한글 조합

    /// 입력기가 보내는 것과 같은 호출을 입력 칸에 보낸다.
    private static func composing(_ model: SearchModel, _ panel: SearchPanel) {
        panel.contentView?.layoutSubtreeIfNeeded()
        spin(0.05)
        guard let field = panel.contentView?.firstTextField, panel.makeFirstResponder(field), let editor = field.currentEditor() as? NSTextView else {
            return check("입력 칸을 찾는다", false)
        }
        let nowhere = NSRange(location: NSNotFound, length: 0), end = NSRange(location: 1, length: 0)
        var seen: [String] = []
        func step(_ body: () -> Void) { body(); spin(0.02); seen.append(model.query) }

        // 조합 중인 글자를 밑줄로 보여주는 방식
        for text in ["ㅇ", "요"] { step { editor.setMarkedText(text, selectedRange: end, replacementRange: nowhere) } }
        step { editor.insertText("요", replacementRange: nowhere); editor.setMarkedText("ㄱ", selectedRange: end, replacementRange: nowhere) }
        for text in ["그", "금"] { step { editor.setMarkedText(text, selectedRange: end, replacementRange: nowhere) } }
        check("조합하는 중에도 검색어가 바뀐다", seen == ["ㅇ", "요", "요ㄱ", "요그", "요금"], "\(seen)")
        check("조합하는 중에 결과가 나온다", wait { !model.results.isEmpty && model.answered == "요금" } && editor.hasMarkedText())
        step { editor.insertText("금", replacementRange: nowhere) }
        check("다 치면 그대로 남는다", model.query == "요금" && !editor.hasMarkedText(), model.query)

        // 이미 넣은 글자를 바꿔 쓰는 방식
        model.query = ""
        spin(0.05)
        seen = []
        step { editor.insertText("ㅇ", replacementRange: nowhere) }
        for text in ["여", "역"] { step { editor.insertText(text, replacementRange: NSRange(location: 0, length: 1)) } }
        check("글자를 바꿔 쓰는 입력 방식도 된다", seen == ["ㅇ", "여", "역"], "\(seen)")
        model.query = ""
        spin(0.05)
        check("앱이 비우면 입력 칸도 빈다", editor.string.isEmpty, editor.string)
    }

    // MARK: ⌘ 단축키와 복사

    private static func commands(_ model: SearchModel, _ panel: SearchPanel) {
        model.query = "공복 혈당"
        check("검색 결과를 고른다", wait { model.answered == "공복 혈당" && model.selected != nil })
        var closed = 0
        let close = model.close
        model.close = { closed += 1 }
        defer { model.close = close }

        func press(_ key: Int, _ modifiers: NSEvent.ModifierFlags, _ characters: String) -> Bool {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0, windowNumber: panel.windowNumber, context: nil,
                                         characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: UInt16(key))!
            return panel.performKeyEquivalent(with: event)
        }
        let settings = model.showSettings
        var openedSettings = false
        model.showSettings = { openedSettings = true }
        check("한글 자판에서도 ⌘ 단축키가 듣는다", press(kVK_ANSI_W, .command, "ㅈ") && press(kVK_ANSI_Comma, .command, ",") && openedSettings)
        model.showSettings = settings
        check("모르는 단축키는 넘긴다", !press(kVK_ANSI_J, .command, "j"))

        var copies = 0
        model.copied = { copies += 1 }
        let pasteboard = NSPasteboard(name: .init("screenshot-search-self-test"))
        model.copyText(to: pasteboard)
        check("글자를 모두 복사한다", (pasteboard.string(forType: .string)?.split(separator: "\n").count ?? 0) > 3 && closed == 1)
        let shot = model.selected!.shot, line = shot.lines.firstIndex { $0.text.contains("혈당") }!, box = shot.lines[line].box
        model.pointer(at: CGPoint(x: box.x + 1, y: box.y + 1))
        check("마우스가 올라간 줄을 안다", model.pointedLine == line)
        model.copyLine(at: CGPoint(x: box.x + 1, y: box.y + 1), to: pasteboard)
        check("누른 줄만 복사한다", pasteboard.string(forType: .string) == shot.lines[line].text)
        model.copyLine(at: CGPoint(x: -50, y: -50), to: pasteboard)
        check("빈 곳을 누르면 아무 일도 없다", copies == 2 && closed == 2)
        model.copyImage(to: pasteboard)
        check("이미지와 파일을 함께 복사한다", pasteboard.data(forType: .png).flatMap(NSImage.init(data:)) != nil
            && (pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL])?.first?.lastPathComponent == shot.url.lastPathComponent && copies == 3)
        pasteboard.releaseGlobally()

        model.query = "제주 튕김"
        check("일부 단어만 맞으면 먼저 없다고 말한다", wait { model.answered == model.query } && model.results.isEmpty && model.hidesSomeWords
            && model.reasons.first == "‘튕김’이 적힌 스크린샷은 없습니다", "\(model.reasons)")
        model.submit()
        check("Return을 누르면 보여준다", !model.results.isEmpty && model.selected != nil && closed == 3)
        model.query = "제주 튕김 "
        check("검색어가 바뀌면 다시 숨긴다", wait { model.answered == model.query } && model.results.isEmpty)

        model.query = ""
        check("검색어가 없으면 최근 것을 모두 볼 수 있다", wait { model.showsRecent && !model.results.isEmpty })
        let shown = model.results.count
        model.showMore()
        check("끝까지 내려오면 더 보여준다", wait { model.results.count > shown } && model.results.count == model.status.counts.read, "\(shown) → \(model.results.count)")

        let first = model.selection
        model.query = "예약"
        _ = wait { model.answered == "예약" }
        model.move(by: 1)
        check("화살표로 고른다", model.selection == model.results[1].id && model.selection != first)
        model.move(by: -5)
        check("목록 끝을 넘지 않는다", model.selection == model.results[0].id)
    }

    // MARK: 서두를 때와 VoiceOver

    private static func hurrying(_ model: SearchModel, _ panel: SearchPanel) {
        model.query = "공복 혈당"
        _ = wait { model.answered == "공복 혈당" }
        let earlier = model.selection
        var chosen: SearchResult.ID?
        model.query = "당근"
        model.whenAnswered { chosen = model.selection }
        check("답이 오기 전에 누른 것은 답이 온 뒤에 한다", chosen == nil && wait { chosen != nil } && chosen != earlier && chosen == model.results.first?.id)
        model.query = "제주 튕김"
        model.submit()
        check("답이 오기 전에 누른 Return도 뜻대로 된다", wait { !model.results.isEmpty && model.answered == "제주 튕김" } && model.showsSomeWords)

        var heard: [String] = []
        let announce = model.announce
        model.announce = { heard.append($0) }
        defer { model.announce = announce }
        model.query = "제주 튕김 "
        model.submit()
        check("일부 단어만 맞는 것도 소리로 알린다", wait { heard.count == 2 } && heard[0].contains("없습니다") && heard[1].hasPrefix("일부 단어만 맞는 것입니다. \(model.results.count)장. "), "\(heard)")
        heard = []
        model.query = "예약"
        _ = wait { model.answered == "예약" }
        model.move(by: 1)
        check("결과와 고른 것을 소리로 알린다", heard.count == 2 && heard[0].hasPrefix("\(model.results.count)장. 예약") && heard[1].contains("예약"), "\(heard)")
        heard = []
        model.query = "공복 혈닥"
        _ = wait { model.answered == "공복 혈닥" }
        check("다르게 찾았으면 그것도 알린다", heard.first?.hasPrefix("‘공복 혈닥’ 대신 ‘공복 혈당’으로 찾았습니다. ") == true, "\(heard)")

        // 창을 닫았다 다시 열면 골라 둔 것이 보이는 자리에서, 버렸던 그림도 다시 읽어서 보여준다. 새로 찾으면 맨 위에서 시작한다.
        func scrolled() -> CGFloat { panel.contentView?.firstScrollView?.contentView.bounds.minY ?? -1 }
        model.query = "이"
        _ = wait { model.answered == "이" }
        model.move(by: 12)
        let far = model.selection
        func isShown() -> Bool { scrolled() > 100 && far.flatMap { model.images.thumbnails[$0] } != nil }
        check("고른 줄까지 목록이 따라간다", far != model.results.first?.id && wait(until: isShown), "\(scrolled())")
        model.images.clear()
        model.restart()
        var isDone = false
        model.whenAnswered { isDone = true }
        check("창을 다시 열어도 고른 것이 보인다", wait { isDone } && model.selection == far && wait(until: isShown), "\(scrolled())")
        model.query = "이 "
        check("새로 찾으면 맨 위에서 시작한다", wait { model.answered == "이 " && scrolled() == 0 } && model.selection == model.results.first?.id, "\(scrolled())")

        model.query = ""
        spin(0.05)
        guard let editor = panel.firstResponder as? NSTextView else { return check("입력 칸", false) }
        let pasteboard = NSPasteboard(name: .init("screenshot-search-self-test"))
        defer { pasteboard.releaseGlobally() }
        for (text, expected) in [("비밀번호\n찾기", 7), (String(repeating: "아주 긴 글\n", count: 200_000), 1_000)] {
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            editor.selectAll(nil)
            let start = ContinuousClock.now
            _ = editor.readSelection(from: pasteboard, type: .string)
            spin(0.02)
            let time = ContinuousClock.now - start
            check("붙여 넣기 \(text.count.formatted())자", model.query.count == expected && !model.query.contains(where: \.isNewline) && time < .seconds(1), "\(model.query.count)자, \(time)")
        }
        model.query = ""
        _ = wait { model.answered == "" }
    }

    // MARK: 새로 찍은 것

    /// 창이 떠 있는 동안 찍은 것이 목록에 들어오고, 다 읽으면 글자도 보이는지. 두 소식은 1초 안에 잇따라 온다.
    private static func arriving() {
        guard let library = try? Library(at: nil) else { return check("새 색인", false) }
        let model = SearchModel(library: library)
        model.isVisible = true
        Task {
            do { try await takeScreenshot(library, model) } catch { check("찍은 것을 넣는다", false, "\(error)") }
        }
        check("창이 떠 있을 때 찍은 것이 목록에 들어온다", wait { model.results.count == 1 })
        check("다 읽으면 글자도 보인다", wait { model.results.first?.shot.lines.isEmpty == false })
        model.openSelected()
        let problem = model.problem
        check("파일 이름을 바꾸면 새 이름을 안다", wait { model.results.first?.shot.url.lastPathComponent == "새 이름.png" })
        check("목록을 새로 고쳐도 띄운 말은 남는다", problem != nil && model.problem == problem, "\(problem ?? "") → \(model.problem ?? "")")

        var status = Indexer.Status()
        (status.counts.read, status.counts.waiting, status.counts.onlyInCloud) = (1, 3, 120)
        model.update(status)
        check("iCloud에만 있는 것은 읽을 장수에 넣지 않는다", model.statusLine.hasPrefix("4장 중 1장 읽음"), model.statusLine)
    }

    private static func takeScreenshot(_ library: Library, _ model: SearchModel) async throws {
        let folder = try await library.addFolder(URL(filePath: "/Users/Shared/스크린샷", directoryHint: .isDirectory))
        func reconcile(_ name: String) async throws { try await library.reconcile(folder: folder.id, with: [FileStamp(path: name, file: 1, size: 1, modified: 1, taken: 1)]) }
        try await reconcile("a.png")
        try await report(library, to: model, changes: 1)
        try await Task.sleep(for: .milliseconds(300))
        guard let job = try await library.nextJob() else { return }
        try await library.save(Reading(width: 10, height: 10, lines: [TextLine(text: "방금 찍은 것", box: Box(x: 0, y: 0, width: 9, height: 9))]), for: job)
        try await report(library, to: model, changes: 2)
        try await Task.sleep(for: .milliseconds(1_500))
        try await reconcile("새 이름.png")
        try await report(library, to: model, changes: 3)
    }

    private static func report(_ library: Library, to model: SearchModel, changes: Int) async throws {
        var status = Indexer.Status()
        status.counts = try await library.counts()
        status.changes = changes
        model.update(status)
    }

    // MARK: 그림

    private static func pictures(_ model: SearchModel, _ panel: SearchPanel, _ folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, query, appearance) in [("search", "공복 혈당", NSAppearance.Name.aqua), ("typo", "당근 케잌", .aqua), ("layout", "dhkdlvkdl", .darkAqua),
                                          ("some-words", "제주 여해 호텔", .aqua), ("some-words-hidden", "제주 여해", .aqua), ("many", "예약", .darkAqua), ("nothing", "없는말입니다", .aqua), ("recent", "", .aqua)] {
            panel.appearance = NSAppearance(named: appearance)
            model.query = query
            var ready = wait { model.answered == query }
            if name == "some-words" { model.showSomeWords() }
            ready = ready && wait { model.results.isEmpty || model.images.preview?.shot == model.selection }
            spin(0.3)
            (panel.firstResponder as? NSTextView)?.setSelectedRange(NSRange(location: (query as NSString).length, length: 0))
            check("그림 \(name)", ready && draw(panel, to: folder.appending(path: "\(name).png")), "답한 검색어 ‘\(model.answered ?? "")’")
        }
    }

    private static func settingsWindow(_ folder: URL) {
        guard let library = try? Library(at: nil) else { return check("설정 화면", false) }
        let settings = SettingsModel(library: library, indexer: Indexer(library: library, reader: Worker(executable: Bundle.main.executableURL!))) {}
        let window = SettingsWindow(contentViewController: NSHostingController(rootView: SettingsView(model: settings)))
        spin(0.3)
        check("그림 settings-first", draw(window, to: folder.appending(path: "settings-first.png")))
        var isReady = false
        Task {
            // 임시 폴더를 쓰면 그 경로에 이 맥 계정의 흔적이 그림으로 남는다. 누구의 것도 아닌 경로를 쓴다.
            _ = try? await library.addFolder(URL(filePath: "/Users/Shared/스크린샷", directoryHint: .isDirectory))
            await settings.load()
            isReady = true
        }
        check("설정이 폴더를 보여준다", wait { isReady && settings.folders.count == 1 })
        spin(0.3)
        check("그림 settings", draw(window, to: folder.appending(path: "settings.png")))
        isReady = false
        Task {
            do { try await folders(settings, library) } catch { check("폴더 바꾸기", false, "\(error)") }
            isReady = true
        }
        _ = wait { isReady }
    }

    private static func folders(_ settings: SettingsModel, _ library: Library) async throws {
        let parent = FileManager.default.temporaryDirectory.appending(path: "screenshot-search-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: parent) }
        func make(_ name: String, permissions: Int = 0o755) throws -> URL {
            let folder = parent.appending(path: name, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: permissions])
            return folder
        }
        let old = settings.folders[0], new = try make("옮긴 곳"), locked = try make("잠긴 곳", permissions: 0)
        // 잠긴 채로는 지워지지 않는다.
        defer { chmod(locked.path(percentEncoded: false), 0o755) }
        try await library.addFolder(old.url, includingEveryImage: true)
        await settings.use(old.url)
        check("같은 폴더를 다시 골라도 ‘모든 이미지’가 남는다", settings.folders.map(\.includesEveryImage) == [true])
        await settings.use(new, replacing: old)
        check("옮긴 폴더를 다시 고르면 자리만 바뀐다", settings.folders.map(\.id) == [old.id] && settings.folders[0].path == new.path(percentEncoded: false) && settings.problem == nil)
        await settings.use(locked)
        check("열 수 없는 폴더는 까닭을 말한다", settings.problem?.contains("권한") == true && settings.folders.count == 1, settings.problem ?? "")
    }

    private static func draw(_ window: NSWindow, to file: URL) -> Bool {
        guard let view = window.contentView else { return false }
        view.layoutSubtreeIfNeeded()
        let size = view.bounds.size
        guard let picture = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height) * 2, bitsPerSample: 8,
                                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return false }
        picture.size = size
        view.cacheDisplay(in: view.bounds, to: picture)
        return (try? picture.representation(using: .png, properties: [:])?.write(to: file)) != nil
    }
}

private extension NSView {
    var firstScrollView: NSScrollView? { (self as? NSScrollView) ?? subviews.lazy.compactMap(\.firstScrollView).first }
}
