import AppKit
import SwiftUI

/// 검색창. 지금 쓰던 앱을 앞에 그대로 둔 채 키보드만 받는다.
final class SearchPanel: NSPanel, NSWindowDelegate {
    static let size = NSSize(width: 900, height: 560)
    private let model: SearchModel

    init(model: SearchModel) {
        self.model = model
        super.init(contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
                   backing: .buffered, defer: true)
        title = "스크린샷 찾기"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        // macOS가 다음에 켤 때 되살리려고 창의 그림을 저장해 두지 않게 한다.
        isRestorable = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient]
        animationBehavior = .utilityWindow
        delegate = self
        let view = NSHostingView(rootView: SearchView(model: model))
        view.sizingOptions = []
        contentView = view
        setContentSize(Self.size)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    func open() {
        // 마우스가 있는 화면의 가운데보다 조금 위에 연다.
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let area = screen?.visibleFrame.insetBy(dx: 12, dy: 12) {
            let size = NSSize(width: min(Self.size.width, area.width), height: min(Self.size.height, area.height))
            setFrame(NSRect(x: area.midX - size.width / 2, y: area.minY + (area.height - size.height) * 0.65, width: size.width, height: size.height), display: false)
        }
        model.isVisible = true
        model.restart()
        model.opened()
        makeKeyAndOrderFront(nil)
        if let field = contentView?.firstTextField {
            makeFirstResponder(field)
            // 전에 찾던 말은 남겨 두되, 바로 치면 지워지게 한다.
            field.currentEditor()?.selectAll(nil)
        }
    }

    override func close() {
        guard isVisible else { return }
        super.close()
        model.isVisible = false
        model.images.clear()
    }

    func windowDidResignKey(_ notification: Notification) { close() }

    /// 메뉴가 없는 앱이라 ⌘ 단축키를 직접 처리한다.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        // 한글 자판이면 글자가 ㅊ으로 온다. 글쇠의 자리로 알아본다.
        guard modifiers.contains(.command), let command = Command(key: event.keyCode, modifiers: modifiers) else {
            return super.performKeyEquivalent(with: event)
        }
        let editor = firstResponder as? NSTextView
        switch command {
        case .open: model.whenAnswered(model.openSelected)
        case .reveal: model.whenAnswered(model.revealSelected)
        case .copy:
            // 검색어를 드래그해 골랐으면 그 글자를 복사한다.
            if let editor, editor.selectedRange().length > 0, editor.selectedRange().length < (editor.string as NSString).length || model.selected == nil { editor.copy(nil) } else { model.whenAnswered { [model] in model.copyImage() } }
        case .copyText: model.whenAnswered { [model] in model.copyText() }
        case .settings: model.showSettings()
        case .close: close()
        case .selectAll: editor?.selectAll(nil)
        case .paste: editor?.pasteAsPlainText(nil)
        case .cut: editor?.cut(nil)
        case .undo: editor?.undoManager?.undo()
        case .redo: editor?.undoManager?.redo()
        }
        return true
    }

    enum Command {
        case open, reveal, copy, copyText, settings, close, selectAll, paste, cut, undo, redo

        init?(key: UInt16, modifiers: NSEvent.ModifierFlags) {
            switch (key, modifiers) {
            case (36, .command), (76, .command): self = .reveal
            case (31, .command): self = .open
            case (8, .command): self = .copy
            case (8, [.command, .option]): self = .copyText
            case (43, .command): self = .settings
            case (13, .command): self = .close
            case (0, .command): self = .selectAll
            case (9, .command): self = .paste
            case (7, .command): self = .cut
            case (6, .command): self = .undo
            case (6, [.command, .shift]): self = .redo
            default: return nil
            }
        }
    }
}

extension NSView {
    var firstTextField: NSTextField? {
        if let field = self as? NSTextField, field.isEditable { return field }
        for view in subviews { if let field = view.firstTextField { return field } }
        return nil
    }
}

/// 한글을 조합하는 중에도 글자를 알려주는 입력 칸. SwiftUI의 TextField는 글자가 완성된 뒤에야 알려준다.
struct SearchField: NSViewRepresentable {
    @Binding var text: String
    let move: (Int) -> Void
    let submit: () -> Void
    let cancel: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        let cell = ComposingCell(textCell: "")
        cell.editor.changed = { [weak coordinator = context.coordinator] in coordinator?.parent.text = $0 }
        cell.isScrollable = true
        cell.usesSingleLineMode = true
        field.cell = cell
        field.isEditable = true
        field.isSelectable = true
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22)
        field.placeholderString = "스크린샷에서 본 말"
        field.setAccessibilityLabel("스크린샷 검색")
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        context.coordinator.parent = self
        // 조합하는 중에 글자를 다시 써넣으면 조합이 끊긴다.
        let isComposing = (field.currentEditor() as? NSTextView)?.hasMarkedText() ?? false
        if !isComposing, (field.currentEditor()?.string ?? field.stringValue) != text { field.stringValue = text }
    }

    @MainActor final class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: SearchField
        init(_ parent: SearchField) { self.parent = parent }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSTextField else { return }
            parent.text = field.currentEditor()?.string ?? field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard !textView.hasMarkedText() else { return false }
            switch selector {
            case #selector(NSResponder.moveDown(_:)): parent.move(1)
            case #selector(NSResponder.moveUp(_:)): parent.move(-1)
            case #selector(NSResponder.scrollPageDown(_:)), #selector(NSResponder.pageDown(_:)): parent.move(7)
            case #selector(NSResponder.scrollPageUp(_:)), #selector(NSResponder.pageUp(_:)): parent.move(-7)
            case #selector(NSResponder.insertNewline(_:)): parent.submit()
            case #selector(NSResponder.cancelOperation(_:)): parent.cancel()
            default: return false
            }
            return true
        }
    }
}

/// 조합 중인 글자까지 알려주는 편집기. 이때 AppKit은 바뀌었다고 알려주지 않는다.
final class ComposingEditor: NSTextView {
    var changed: ((String) -> Void)?

    override func setMarkedText(_ string: Any, selectedRange: NSRange, replacementRange: NSRange) {
        super.setMarkedText(string, selectedRange: selectedRange, replacementRange: replacementRange)
        changed?(self.string)
    }

    override func unmarkText() {
        super.unmarkText()
        changed?(string)
    }

    /// 아주 긴 글을 붙이면 AppKit이 한 줄로 펴느라 오래 멈춘다. 검색은 어차피 앞부분만 본다.
    override func readSelection(from pasteboard: NSPasteboard, type: NSPasteboard.PasteboardType) -> Bool {
        guard let text = pasteboard.string(forType: .string), text.utf16.count > 1_000 else { return super.readSelection(from: pasteboard, type: type) }
        insertText(String(text.prefix(1_000).map { $0.isNewline ? " " : $0 }), replacementRange: selectedRange())
        return true
    }
}

final class ComposingCell: NSTextFieldCell {
    lazy var editor: ComposingEditor = {
        let editor = ComposingEditor(frame: .zero)
        editor.isFieldEditor = true
        // 찾는 말을 macOS가 고치거나 이어서 써 주면 안 된다.
        editor.inlinePredictionType = .no
        editor.isAutomaticTextCompletionEnabled = false
        editor.isAutomaticSpellingCorrectionEnabled = false
        editor.isAutomaticTextReplacementEnabled = false
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        return editor
    }()
    override func fieldEditor(for controlView: NSView) -> NSTextView? { editor }
}
