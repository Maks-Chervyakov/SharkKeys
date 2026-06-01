import Foundation

public enum ShortcutActionKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case copy
    case paste
    case back
    case forward
    case customHotkey

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .copy: return "Copy"
        case .paste: return "Paste"
        case .back: return "Back"
        case .forward: return "Forward"
        case .customHotkey: return "Custom Hotkey"
        }
    }
}

public struct ShortcutAction: Codable, Equatable, Hashable, Sendable {
    public var kind: ShortcutActionKind
    public var customHotkey: Hotkey?

    public init(kind: ShortcutActionKind, customHotkey: Hotkey? = nil) {
        self.kind = kind
        self.customHotkey = customHotkey
    }

    public static let copy = ShortcutAction(kind: .copy)
    public static let paste = ShortcutAction(kind: .paste)
    public static let back = ShortcutAction(kind: .back)
    public static let forward = ShortcutAction(kind: .forward)

    public var resolvedHotkey: Hotkey? {
        switch kind {
        case .copy: return .copy
        case .paste: return .paste
        case .back: return .back
        case .forward: return .forward
        case .customHotkey: return customHotkey
        }
    }

    public var displayName: String {
        switch kind {
        case .customHotkey:
            return customHotkey?.displayName ?? "Custom Hotkey"
        default:
            return kind.displayName
        }
    }
}
