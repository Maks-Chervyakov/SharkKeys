import Foundation
import SideButtonMapperCore

struct CheckFailure: Error, CustomStringConvertible {
    var description: String
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CheckFailure(description: message)
    }
}

func testDefaultSettingsContainCopyPasteBindings() throws {
    let settings = AppSettings.defaults.normalized()

    try expect(settings.bindings.count == 2, "Expected two default bindings")
    try expect(settings.bindings[0].id == .sideButtonOne, "Expected first side button binding")
    try expect(settings.bindings[0].action == .copy, "Expected side button one to copy")
    try expect(settings.bindings[1].id == .sideButtonTwo, "Expected second side button binding")
    try expect(settings.bindings[1].action == .paste, "Expected side button two to paste")
}

func testMouseButtonEventResolvesToConfiguredAction() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(source: .mouseButton, buttonNumber: 3)

    let event = CapturedInputEvent(
        source: .mouseButton,
        buttonNumber: 3,
        deviceVendorID: 0x1d57,
        deviceProductID: 0xfa60,
        deviceProductName: "2.4G Wireless Device",
        deviceIsBuiltIn: false
    )

    try expect(BindingResolver(settings: settings).action(for: event) == .copy, "Expected mouse button 3 to resolve to copy")
}

func testResolverAllowsDifferentExternalDevicesBeforeCalibrationLocksDevice() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(source: .mouseButton, buttonNumber: 3)

    let event = CapturedInputEvent(
        source: .mouseButton,
        buttonNumber: 3,
        deviceVendorID: 0x1234,
        deviceProductID: 0x5678,
        deviceProductName: "Other Mouse",
        deviceIsBuiltIn: false
    )

    try expect(BindingResolver(settings: settings).action(for: event) == .copy, "Expected generic external trigger to support other mice")
}

func testResolverIgnoresDifferentDeviceWhenTriggerCapturedSpecificDevice() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(
        source: .mouseButton,
        buttonNumber: 3,
        deviceMatcher: .legacyWirelessReceiver
    )

    let event = CapturedInputEvent(
        source: .mouseButton,
        buttonNumber: 3,
        deviceVendorID: 0x1234,
        deviceProductID: 0x5678,
        deviceProductName: "Other Mouse",
        deviceIsBuiltIn: false
    )

    try expect(BindingResolver(settings: settings).action(for: event) == nil, "Expected calibrated device trigger to ignore other devices")
}

func testResolverIgnoresBuiltInDevices() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(source: .mouseButton, buttonNumber: 3)

    let event = CapturedInputEvent(
        source: .mouseButton,
        buttonNumber: 3,
        deviceVendorID: 0,
        deviceProductID: 0,
        deviceProductName: "Apple Internal Keyboard / Trackpad",
        deviceIsBuiltIn: true
    )

    try expect(BindingResolver(settings: settings).action(for: event) == nil, "Expected built-in trackpad to be ignored")
}

func testResolverIgnoresDisabledBindings() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(source: .mouseButton, buttonNumber: 3)
    settings.bindings[0].isEnabled = false

    let event = CapturedInputEvent(
        source: .mouseButton,
        buttonNumber: 3,
        deviceVendorID: 0x1d57,
        deviceProductID: 0xfa60,
        deviceProductName: "2.4G Wireless Device",
        deviceIsBuiltIn: false
    )

    try expect(BindingResolver(settings: settings).action(for: event) == nil, "Expected disabled binding to be ignored")
}

func testBuiltInActionsResolveToMacHotkeys() throws {
    try expect(ShortcutAction.copy.resolvedHotkey == Hotkey(keyCode: 8, modifiers: [.command]), "Expected copy to resolve to Cmd+C")
    try expect(ShortcutAction.paste.resolvedHotkey == Hotkey(keyCode: 9, modifiers: [.command]), "Expected paste to resolve to Cmd+V")
    try expect(ShortcutAction.back.resolvedHotkey == Hotkey(keyCode: 33, modifiers: [.command]), "Expected back to resolve to Cmd+[")
    try expect(ShortcutAction.forward.resolvedHotkey == Hotkey(keyCode: 30, modifiers: [.command]), "Expected forward to resolve to Cmd+]")
}

func testCustomActionUsesCustomHotkey() throws {
    let custom = Hotkey(keyCode: 12, modifiers: [.command, .shift])
    let action = ShortcutAction(kind: .customHotkey, customHotkey: custom)

    try expect(action.resolvedHotkey == custom, "Expected custom action to resolve to custom hotkey")
}

func testCustomActionWithoutHotkeyDoesNotResolve() throws {
    let action = ShortcutAction(kind: .customHotkey, customHotkey: nil)

    try expect(action.resolvedHotkey == nil, "Expected empty custom action not to resolve")
}

func testSettingsRoundTrip() throws {
    var settings = AppSettings.defaults
    settings.bindings[0].trigger = InputTrigger(source: .keyCombo, keyCode: 8, modifiers: [.control])
    settings.bindings[1].trigger = InputTrigger(source: .mouseButton, buttonNumber: 4)
    settings.launchAtLogin = true

    let data = try JSONEncoder().encode(settings)
    let decoded = try JSONDecoder().decode(AppSettings.self, from: data)

    try expect(decoded.normalized() == settings.normalized(), "Expected settings to survive Codable round trip")
}

func testMissingDefaultBindingIsRestoredDuringNormalization() throws {
    let settings = AppSettings(bindings: [
        SideButtonBinding(id: .sideButtonOne, trigger: InputTrigger(source: .mouseButton, buttonNumber: 3), action: .copy)
    ])

    let normalized = settings.normalized()

    try expect(normalized.bindings.count == 2, "Expected normalization to restore missing default binding")
    try expect(normalized.bindings.contains { $0.id == .sideButtonTwo }, "Expected side button two binding after normalization")
}

try testDefaultSettingsContainCopyPasteBindings()
try testMouseButtonEventResolvesToConfiguredAction()
try testResolverAllowsDifferentExternalDevicesBeforeCalibrationLocksDevice()
try testResolverIgnoresDifferentDeviceWhenTriggerCapturedSpecificDevice()
try testResolverIgnoresBuiltInDevices()
try testResolverIgnoresDisabledBindings()
try testBuiltInActionsResolveToMacHotkeys()
try testCustomActionUsesCustomHotkey()
try testCustomActionWithoutHotkeyDoesNotResolve()
try testSettingsRoundTrip()
try testMissingDefaultBindingIsRestoredDuringNormalization()

print("SideButtonMapperCoreChecks passed")
