import AppKit
import Carbon.HIToolbox

/// 고를 수 있는 단축키. macOS의 스크린샷 단축키(⌃⇧⌘3, 4)와 가까운 자리를 먼저 둔다.
///
/// 다른 앱이 같은 단축키를 쓰는지는 알 수 없다. 두 앱이 함께 등록할 수 있고, 그러면 둘 다 반응한다.
/// 그래서 Shottr, TextSniper, Xcode와 겹치는 ⇧⌘2를 처음 값으로 쓰지 않는다.
enum Shortcut: String, CaseIterable, Identifiable {
    case controlShiftCommand2, shiftCommand2, optionCommand2, controlShiftCommandF, none

    var id: Self { self }

    /// 화면에 보이는 이름. 끄면 nil.
    var label: String? {
        switch self {
        case .controlShiftCommand2: "⌃⇧⌘2"
        case .shiftCommand2: "⇧⌘2"
        case .optionCommand2: "⌥⌘2"
        case .controlShiftCommandF: "⌃⇧⌘F"
        case .none: nil
        }
    }

    fileprivate var keys: (code: Int, modifiers: Int)? {
        switch self {
        case .controlShiftCommand2: (kVK_ANSI_2, controlKey | shiftKey | cmdKey)
        case .shiftCommand2: (kVK_ANSI_2, shiftKey | cmdKey)
        case .optionCommand2: (kVK_ANSI_2, optionKey | cmdKey)
        case .controlShiftCommandF: (kVK_ANSI_F, controlKey | shiftKey | cmdKey)
        case .none: nil
        }
    }
}

/// 다른 앱을 쓰는 중에도 듣는 단축키. 손쉬운 사용 권한이 필요 없다.
@MainActor final class HotKey {
    private var reference: EventHotKeyRef?
    private static var action: (() -> Void)?
    private static var handler: EventHandlerRef?
    static let signature: OSType = 0x53534854 // "SSHT"

    /// 등록하지 못하면 nil.
    init?(_ shortcut: Shortcut, action: @escaping () -> Void) {
        guard let keys = shortcut.keys else { return nil }
        Self.listen()
        Self.action = action
        let status = RegisterEventHotKey(UInt32(keys.code), UInt32(keys.modifiers), EventHotKeyID(signature: Self.signature, id: 1),
                                         GetEventDispatcherTarget(), 0, &reference)
        guard status == noErr else { return nil }
    }

    isolated deinit { if let reference { UnregisterEventHotKey(reference) } }

    private static func listen() {
        guard handler == nil else { return }
        var kind = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, _, _ in
            MainActor.assumeIsolated { HotKey.action?() }
            return noErr
        }, 1, &kind, nil, &handler)
    }
}
