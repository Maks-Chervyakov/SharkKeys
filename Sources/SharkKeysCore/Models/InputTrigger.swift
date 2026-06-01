import Foundation

public enum InputTriggerSource: String, Codable, Equatable, Hashable, Sendable {
    case mouseButton
    case keyCombo
    case hidElement
}

public struct InputTrigger: Codable, Equatable, Hashable, Sendable {
    public var source: InputTriggerSource
    public var buttonNumber: Int?
    public var keyCode: UInt16?
    public var modifiers: Set<HotkeyModifier>
    public var usagePage: Int?
    public var usage: Int?
    public var deviceMatcher: DeviceMatcher?

    public init(
        source: InputTriggerSource,
        buttonNumber: Int? = nil,
        keyCode: UInt16? = nil,
        modifiers: Set<HotkeyModifier> = [],
        usagePage: Int? = nil,
        usage: Int? = nil,
        deviceMatcher: DeviceMatcher? = nil
    ) {
        self.source = source
        self.buttonNumber = buttonNumber
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.usagePage = usagePage
        self.usage = usage
        self.deviceMatcher = deviceMatcher
    }

    public func matches(_ event: CapturedInputEvent, fallbackDevice: DeviceMatcher) -> Bool {
        let matcher = deviceMatcher ?? fallbackDevice
        guard matcher.matches(
            vendorID: event.deviceVendorID,
            productID: event.deviceProductID,
            productName: event.deviceProductName,
            isBuiltIn: event.deviceIsBuiltIn
        ) else {
            return false
        }

        guard source == event.source else {
            return false
        }

        switch source {
        case .mouseButton:
            return buttonNumber == event.buttonNumber
        case .keyCombo:
            return keyCode == event.keyCode && modifiers == event.modifiers
        case .hidElement:
            return usagePage == event.usagePage && usage == event.usage
        }
    }

    public var displayName: String {
        switch source {
        case .mouseButton:
            if let buttonNumber {
                return "Mouse button \(buttonNumber)"
            }
            return "Mouse button"
        case .keyCombo:
            let hotkey = Hotkey(keyCode: keyCode ?? 0, modifiers: modifiers)
            return hotkey.displayName
        case .hidElement:
            return "HID \(usagePage ?? 0):\(usage ?? 0)"
        }
    }

    public var deviceDisplayName: String {
        deviceMatcher?.displayName ?? "Any configured device"
    }
}

public struct CapturedInputEvent: Equatable, Hashable, Sendable {
    public var source: InputTriggerSource
    public var buttonNumber: Int?
    public var keyCode: UInt16?
    public var modifiers: Set<HotkeyModifier>
    public var usagePage: Int?
    public var usage: Int?
    public var deviceVendorID: Int?
    public var deviceProductID: Int?
    public var deviceProductName: String?
    public var deviceIsBuiltIn: Bool?

    public init(
        source: InputTriggerSource,
        buttonNumber: Int? = nil,
        keyCode: UInt16? = nil,
        modifiers: Set<HotkeyModifier> = [],
        usagePage: Int? = nil,
        usage: Int? = nil,
        deviceVendorID: Int? = nil,
        deviceProductID: Int? = nil,
        deviceProductName: String? = nil,
        deviceIsBuiltIn: Bool? = nil
    ) {
        self.source = source
        self.buttonNumber = buttonNumber
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.usagePage = usagePage
        self.usage = usage
        self.deviceVendorID = deviceVendorID
        self.deviceProductID = deviceProductID
        self.deviceProductName = deviceProductName
        self.deviceIsBuiltIn = deviceIsBuiltIn
    }

    public func trigger(capturingDevice: Bool = true) -> InputTrigger {
        InputTrigger(
            source: source,
            buttonNumber: buttonNumber,
            keyCode: keyCode,
            modifiers: modifiers,
            usagePage: usagePage,
            usage: usage,
            deviceMatcher: capturingDevice ? deviceMatcher : nil
        )
    }

    public var displayName: String {
        trigger().displayName
    }

    public var deviceMatcher: DeviceMatcher? {
        guard let deviceVendorID, let deviceProductID else {
            return nil
        }

        return DeviceMatcher(
            vendorID: deviceVendorID,
            productID: deviceProductID,
            productName: deviceProductName,
            requiresExternalDevice: true
        )
    }
}
