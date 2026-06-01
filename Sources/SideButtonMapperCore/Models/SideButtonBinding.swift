import Foundation

public enum BindingSlot: String, Codable, CaseIterable, Identifiable, Sendable {
    case sideButtonOne
    case sideButtonTwo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sideButtonOne: return "Side Button 1"
        case .sideButtonTwo: return "Side Button 2"
        }
    }
}

public struct SideButtonBinding: Codable, Equatable, Hashable, Identifiable, Sendable {
    public var id: BindingSlot
    public var trigger: InputTrigger?
    public var action: ShortcutAction
    public var isEnabled: Bool

    public init(
        id: BindingSlot,
        trigger: InputTrigger? = nil,
        action: ShortcutAction,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.trigger = trigger
        self.action = action
        self.isEnabled = isEnabled
    }

    public static let defaultBindings: [SideButtonBinding] = [
        SideButtonBinding(id: .sideButtonOne, action: .copy),
        SideButtonBinding(id: .sideButtonTwo, action: .paste)
    ]
}
