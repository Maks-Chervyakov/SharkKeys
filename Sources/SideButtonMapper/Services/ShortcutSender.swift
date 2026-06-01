import ApplicationServices
import Foundation
import SideButtonMapperCore

final class ShortcutSender {
    private let source = CGEventSource(stateID: .hidSystemState)

    func send(_ hotkey: Hotkey) {
        guard
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: hotkey.keyCode, keyDown: true),
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: hotkey.keyCode, keyDown: false)
        else {
            AppLog.events.error("Failed to create CGEvent for keyCode \(hotkey.keyCode)")
            return
        }

        let flags = CGEventFlags(modifiers: hotkey.modifiers)
        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.setIntegerValueField(.eventSourceUserData, value: EventTapInputConverter.generatedEventMarker)
        keyUp.setIntegerValueField(.eventSourceUserData, value: EventTapInputConverter.generatedEventMarker)

        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }
}

extension CGEventFlags {
    init(modifiers: Set<HotkeyModifier>) {
        var flags: CGEventFlags = []

        if modifiers.contains(.command) {
            flags.insert(.maskCommand)
        }
        if modifiers.contains(.option) {
            flags.insert(.maskAlternate)
        }
        if modifiers.contains(.control) {
            flags.insert(.maskControl)
        }
        if modifiers.contains(.shift) {
            flags.insert(.maskShift)
        }

        self = flags
    }
}
