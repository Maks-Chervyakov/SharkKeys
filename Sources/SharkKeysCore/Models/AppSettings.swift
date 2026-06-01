import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public var isRemappingEnabled: Bool
    public var suppressOriginalEvents: Bool
    public var launchAtLogin: Bool
    public var selectedDevice: DeviceMatcher
    public var bindings: [SharkBinding]

    public init(
        isRemappingEnabled: Bool = true,
        suppressOriginalEvents: Bool = true,
        launchAtLogin: Bool = false,
        selectedDevice: DeviceMatcher = .externalHIDDevice,
        bindings: [SharkBinding] = SharkBinding.defaultBindings
    ) {
        self.isRemappingEnabled = isRemappingEnabled
        self.suppressOriginalEvents = suppressOriginalEvents
        self.launchAtLogin = launchAtLogin
        self.selectedDevice = selectedDevice
        self.bindings = bindings
    }

    public static let defaults = AppSettings()

    public func normalized() -> AppSettings {
        var copy = self
        if copy.selectedDevice == .attackSharkX6Receiver {
            copy.selectedDevice = .externalHIDDevice
        }
        for slot in BindingSlot.allCases where !copy.bindings.contains(where: { $0.id == slot }) {
            if let defaultBinding = SharkBinding.defaultBindings.first(where: { $0.id == slot }) {
                copy.bindings.append(defaultBinding)
            }
        }
        copy.bindings.sort { $0.id.rawValue < $1.id.rawValue }
        return copy
    }
}
