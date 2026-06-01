import ApplicationServices
import Foundation
import SideButtonMapperCore

enum EventTapInputConverter {
    static let generatedEventMarker: Int64 = 0x53484B5953

    static func isGenerated(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(.eventSourceUserData) == generatedEventMarker
    }

    static func capturedEvent(
        type: CGEventType,
        event: CGEvent,
        correlatedSample: HIDInputSample?
    ) -> CapturedInputEvent? {
        switch type {
        case .otherMouseDown:
            let buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber))
            return CapturedInputEvent(
                source: .mouseButton,
                buttonNumber: buttonNumber,
                deviceVendorID: correlatedSample?.deviceVendorID,
                deviceProductID: correlatedSample?.deviceProductID,
                deviceProductName: correlatedSample?.deviceProductName,
                deviceIsBuiltIn: correlatedSample?.deviceIsBuiltIn
            )
        case .keyDown:
            let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
            return CapturedInputEvent(
                source: .keyCombo,
                keyCode: keyCode,
                modifiers: Set(hotkeyModifiersFrom: event.flags),
                deviceVendorID: correlatedSample?.deviceVendorID,
                deviceProductID: correlatedSample?.deviceProductID,
                deviceProductName: correlatedSample?.deviceProductName,
                deviceIsBuiltIn: correlatedSample?.deviceIsBuiltIn
            )
        default:
            return nil
        }
    }
}

extension Set where Element == HotkeyModifier {
    init(hotkeyModifiersFrom flags: CGEventFlags) {
        var modifiers: Set<HotkeyModifier> = []

        if flags.contains(.maskCommand) {
            modifiers.insert(.command)
        }
        if flags.contains(.maskAlternate) {
            modifiers.insert(.option)
        }
        if flags.contains(.maskControl) {
            modifiers.insert(.control)
        }
        if flags.contains(.maskShift) {
            modifiers.insert(.shift)
        }

        self = modifiers
    }
}
