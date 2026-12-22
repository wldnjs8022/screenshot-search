import AppKit
import ShotCore
import SwiftUI

/// 메뉴가 없는 앱이라 ⌘W를 직접 받는다.
final class SettingsWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard event.keyCode == 13, event.modifierFlags.intersection([.command, .option, .control, .shift]) == .command else { return super.performKeyEquivalent(with: event) }
        close()
        return true
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var model: SearchModel?
    private var settings: SettingsModel?
    private var panel: SearchPanel?
    private var settingsWindow: NSWindow?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        endEarlierCopies()
        guard let library = openLibrary() else { return NSApp.terminate(nil) }
        let indexer = Indexer(library: library, reader: Worker(executable: Bundle.main.executableURL!))
        let model = SearchModel(library: library)
        let settings = SettingsModel(library: library, indexer: indexer) { [weak self] in self?.togglePanel() }
        let panel = SearchPanel(model: model)
        // 폴더가 바뀌면 신호가 오지만, 디스크를 뺐다 꽂은 것처럼 놓치는 것도 있다. 창을 열 때와 디스크를 꽂을 때 한 번 더 본다.
        let look: @Sendable () -> Void = { Task { try? await indexer.watch() } }
        model.opened = look
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didMountNotification, object: nil, queue: nil) { _ in look() }
        model.close = { [weak panel] in panel?.close() }
        model.showSettings = { [weak self] in self?.showSettings() }
        model.copied = { [weak self] in self?.showCopied() }
        model.announce = { [weak self, weak panel] text in if let panel { self?.announce(text, from: panel) } }
        (self.model, self.settings, self.panel) = (model, settings, panel)
        makeStatusItem()

        Task {
            for await status in indexer.updates {
                model.update(status)
                settings.status = status
            }
        }
        Task {
            await settings.load()
            if settings.folders.isEmpty { showSettings() }
        }
    }

    /// --library <파일>은 자기 색인을 건드리지 않고 시험해 볼 때 쓴다.
    private let testLibrary = CommandLine.arguments.firstIndex(of: "--library").flatMap { CommandLine.arguments.dropFirst($0 + 1).first }.map { URL(filePath: $0) }

    /// 다른 폴더에 있는 같은 앱이 이미 켜져 있으면 끝낸다. 둘 다 있으면 단축키 한 번에 창이 두 개 뜬다.
    private func endEarlierCopies() {
        guard testLibrary == nil, let name = Bundle.main.bundleIdentifier else { return }
        for other in NSRunningApplication.runningApplications(withBundleIdentifier: name) where other != .current { other.terminate() }
    }

    /// 색인은 이미지에서 다시 만들 수 있다. 파일이 깨졌으면 물어보고 새로 만든다. 디스크가 꽉 찬 것처럼 색인이 멀쩡할 때는 지우자고 하지 않는다.
    private func openLibrary() -> Library? {
        let place = testLibrary ?? Library.standardLocation
        do { return try Library(at: place) } catch {
            let isHopeless = (error as? DatabaseError)?.isHopeless == true
            let alert = NSAlert()
            alert.messageText = "색인을 열 수 없습니다"
            alert.informativeText = (isHopeless ? "색인을 지우고 새로 만들 수 있습니다. 스크린샷은 그대로 있고, 폴더는 다시 골라야 합니다."
                : "색인은 그대로 있습니다. 디스크에 빈 곳이 있는지, 다른 프로그램이 색인을 쓰고 있는지 확인하고 앱을 다시 여세요.") + "\n\n\(error.localizedDescription)"
            if isHopeless { alert.addButton(withTitle: "새로 만들기") }
            alert.addButton(withTitle: "종료")
            NSApp.activate()
            guard alert.runModal() == .alertFirstButtonReturn, isHopeless else { return nil }
            Library.remove(at: place)
            return try? Library(at: place)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        panel?.open()
        return false
    }

    private func togglePanel() {
        guard let panel else { return }
        if panel.isVisible { panel.close() } else { panel.open() }
    }

    // MARK: 메뉴 막대

    private static let icon = NSImage(systemSymbolName: "text.magnifyingglass", accessibilityDescription: "스크린샷 검색")

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = Self.icon
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    /// 복사하면 창이 바로 닫힌다. 바로 ⌘V를 누를 수 있어야 하기 때문이다. 대신 메뉴 막대에서 알린다.
    private func showCopied() {
        guard let button = statusItem?.button else { return }
        button.image = NSImage(systemSymbolName: "checkmark", accessibilityDescription: "복사했습니다")
        announce("복사했습니다", from: button)
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            button.image = Self.icon
        }
    }

    private func announce(_ text: String, from element: Any) {
        NSAccessibility.post(element: element, notification: .announcementRequested, userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: "스크린샷 찾기\(settings?.shortcut.label.map { "  \($0)" } ?? "")", action: #selector(openPanel), keyEquivalent: "").target = self
        let state = NSMenuItem(title: model?.statusLine ?? "", action: nil, keyEquivalent: "")
        state.isEnabled = false
        menu.addItem(state)
        menu.addItem(.separator())
        menu.addItem(withTitle: "설정…", action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func openPanel() { panel?.open() }

    @objc private func showSettings() {
        guard let settings else { return }
        panel?.close()
        if settingsWindow == nil {
            let window = SettingsWindow(contentViewController: NSHostingController(rootView: SettingsView(model: settings)))
            window.title = "스크린샷 검색 설정"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.isRestorable = false
            window.center()
            settingsWindow = window
        }
        Task { await settings.refresh() }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
