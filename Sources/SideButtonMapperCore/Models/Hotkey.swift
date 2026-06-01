import Foundation

public enum HotkeyModifier: String, Codable, CaseIterable, Hashable, Sendable {
    case command
    case option
    case control
    case shift

    public var displayName: String {
        switch self {
        case .command: return "Command"
        case .option: return "Option"
        case .control: return "Control"
        case .shift: return "Shift"
        }
    }

    public var symbol: String {
        switch self {
        case .command: return "Cmd"
        case .option: return "Opt"
        case .control: return "Ctrl"
        case .shift: return "Shift"
        }
    }
}

public struct Hotkey: Codable, Equatable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiers: Set<HotkeyModifier>

    public init(keyCode: UInt16, modifiers: Set<HotkeyModifier>) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    public static let copy = Hotkey(keyCode: 8, modifiers: [.command])
    public static let paste = Hotkey(keyCode: 9, modifiers: [.command])
    public static let back = Hotkey(keyCode: 33, modifiers: [.command])
    public static let forward = Hotkey(keyCode: 30, modifiers: [.command])

    public var displayName: String {
        let modifierText = HotkeyModifier.allCases
            .filter { modifiers.contains($0) }
            .map(\.symbol)
            .joined(separator: "+")

        if modifierText.isEmpty {
            return "Key \(keyCode)"
        }

        return "\(modifierText)+Key \(keyCode)"
    }
}
