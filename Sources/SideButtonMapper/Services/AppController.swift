import AppKit
import Combine
import Foundation
import SideButtonMapperCore

final class AppController: ObservableObject {
    @Published private(set) var settings: AppSettings
    @Published private(set) var permissionSnapshot = PermissionService.snapshot()
    @Published private(set) var deviceStatus: HIDDeviceStatus = .disconnected
    @Published private(set) var loginItemStatus = LoginItemService.status()
    @Published private(set) var eventTapMessage = "Event tap not started"
    @Published private(set) var lastInputDescription = "No input captured"
    @Published private(set) var calibrationSlot: BindingSlot?

    private let store: SettingsStore
    private let hidMonitor: HIDDeviceMonitor
    private let eventTap = EventTapService()
    private let shortcutSender = ShortcutSender()

    private var hasStarted = false
    private var lastHIDInput: HIDInputSample?
    private var fallbackCalibrationWork: DispatchWorkItem?

    init(store: SettingsStore = SettingsStore()) {
        self.store = store
        let loadedSettings = store.load()
        self.settings = loadedSettings
        self.hidMonitor = HIDDeviceMonitor(matcher: loadedSettings.selectedDevice)
    }

    var menuStatusText: String {
        if !permissionSnapshot.eventCaptureReady {
            return "Permissions required"
        }

        if !deviceStatus.isConnected {
            return "No external mouse detected"
        }

        if !settings.isRemappingEnabled {
            return "Remapping disabled"
        }

        return "Ready"
    }

    var isEventTapRunning: Bool {
        eventTap.isRunning
    }

    func start() {
        guard !hasStarted else {
            return
        }

        hasStarted = true
        hidMonitor.onStatusChange = { [weak self] status in
            DispatchQueue.main.async {
                self?.deviceStatus = status
            }
        }
        hidMonitor.onInput = { [weak self] sample in
            DispatchQueue.main.async {
                self?.handleHIDInput(sample)
            }
        }
        hidMonitor.start()
        refreshPermissions()
        refreshLoginItemStatus()
    }

    func stop() {
        eventTap.stop()
        hidMonitor.stop()
    }

    func refreshPermissions() {
        permissionSnapshot = PermissionService.snapshot()
        restartEventTap()
    }

    func requestPermissions() {
        PermissionService.requestAccessibility()
        PermissionService.requestInputMonitoring()
        refreshPermissions()
    }

    func openPrivacySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }

        NSWorkspace.shared.open(url)
    }

    func setRemappingEnabled(_ enabled: Bool) {
        updateSettings { settings in
            settings.isRemappingEnabled = enabled
        }
        restartEventTap()
    }

    func setSuppressOriginalEvents(_ enabled: Bool) {
        updateSettings { settings in
            settings.suppressOriginalEvents = enabled
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LoginItemService.setEnabled(enabled)
            updateSettings { settings in
                settings.launchAtLogin = enabled
            }
        } catch {
            loginItemStatus = .unavailable(error.localizedDescription)
            AppLog.app.error("Failed to update login item: \(error.localizedDescription)")
        }
        refreshLoginItemStatus()
    }

    func refreshLoginItemStatus() {
        loginItemStatus = LoginItemService.status()
    }

    func binding(for slot: BindingSlot) -> SideButtonBinding {
        settings.normalized().bindings.first { $0.id == slot }
            ?? SideButtonBinding.defaultBindings.first { $0.id == slot }
            ?? SideButtonBinding(id: slot, action: .copy)
    }

    func setBindingEnabled(slot: BindingSlot, enabled: Bool) {
        updateBinding(slot: slot) { binding in
            binding.isEnabled = enabled
        }
    }

    func setActionKind(slot: BindingSlot, kind: ShortcutActionKind) {
        updateBinding(slot: slot) { binding in
            let previousCustomHotkey = binding.action.customHotkey
            binding.action = ShortcutAction(kind: kind, customHotkey: previousCustomHotkey ?? Hotkey.copy)
        }
    }

    func setCustomKeyCode(slot: BindingSlot, keyCode: UInt16) {
        updateBinding(slot: slot) { binding in
            var hotkey = binding.action.customHotkey ?? Hotkey(keyCode: keyCode, modifiers: [.command])
            hotkey.keyCode = keyCode
            binding.action = ShortcutAction(kind: .customHotkey, customHotkey: hotkey)
        }
    }

    func setCustomModifier(slot: BindingSlot, modifier: HotkeyModifier, enabled: Bool) {
        updateBinding(slot: slot) { binding in
            var hotkey = binding.action.customHotkey ?? Hotkey(keyCode: 8, modifiers: [])
            if enabled {
                hotkey.modifiers.insert(modifier)
            } else {
                hotkey.modifiers.remove(modifier)
            }
            binding.action = ShortcutAction(kind: .customHotkey, customHotkey: hotkey)
        }
    }

    func beginCalibration(slot: BindingSlot) {
        calibrationSlot = slot
        lastInputDescription = "Press the mouse button for \(slot.displayName)"
        restartEventTap()
    }

    func cancelCalibration() {
        calibrationSlot = nil
        fallbackCalibrationWork?.cancel()
        fallbackCalibrationWork = nil
    }

    private func handleHIDInput(_ sample: HIDInputSample) {
        lastHIDInput = sample
        lastInputDescription = sample.likelyCapturedEvent.displayName

        guard calibrationSlot != nil else {
            handleHIDElementFallback(sample)
            return
        }

        fallbackCalibrationWork?.cancel()
        let fallback = DispatchWorkItem { [weak self] in
            guard let self, self.calibrationSlot != nil else {
                return
            }
            self.completeCalibration(with: sample.likelyCapturedEvent)
        }
        fallbackCalibrationWork = fallback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: fallback)
    }

    private func handleHIDElementFallback(_ sample: HIDInputSample) {
        guard settings.isRemappingEnabled else {
            return
        }

        let resolver = BindingResolver(settings: settings)
        guard
            let action = resolver.action(for: sample.hidElementCapturedEvent),
            let hotkey = action.resolvedHotkey
        else {
            return
        }

        shortcutSender.send(hotkey)
    }

    private func handleEventTap(type: CGEventType, event: CGEvent) -> EventTapDecision {
        guard !EventTapInputConverter.isGenerated(event) else {
            return .pass
        }

        let correlatedSample = recentCorrelatedSample(for: type, event: event)
        guard let capturedEvent = EventTapInputConverter.capturedEvent(
            type: type,
            event: event,
            correlatedSample: correlatedSample
        ) else {
            return .pass
        }

        guard capturedEvent.deviceVendorID != nil, capturedEvent.deviceProductID != nil else {
            return .pass
        }

        if calibrationSlot != nil {
            fallbackCalibrationWork?.cancel()
            completeCalibration(with: capturedEvent)
            return .suppress
        }

        let resolver = BindingResolver(settings: settings)
        guard let action = resolver.action(for: capturedEvent), let hotkey = action.resolvedHotkey else {
            return .pass
        }

        shortcutSender.send(hotkey)
        return settings.suppressOriginalEvents ? .suppress : .pass
    }

    private func recentCorrelatedSample(for type: CGEventType, event: CGEvent) -> HIDInputSample? {
        guard let sample = lastHIDInput else {
            return nil
        }

        guard Date().timeIntervalSince(sample.timestamp) < 0.35 else {
            return nil
        }

        guard settings.selectedDevice.matches(
            vendorID: sample.deviceVendorID,
            productID: sample.deviceProductID,
            productName: sample.deviceProductName,
            isBuiltIn: sample.deviceIsBuiltIn
        ) else {
            return nil
        }

        switch type {
        case .otherMouseDown:
            let buttonNumber = Int(event.getIntegerValueField(.mouseEventButtonNumber))
            guard sample.usagePage == 0x09 else {
                return nil
            }
            return sample.usage == buttonNumber || sample.usage == buttonNumber + 1 ? sample : nil
        case .keyDown:
            return sample.usagePage == 0x07 || sample.usagePage == 0x0C ? sample : nil
        default:
            return nil
        }
    }

    private func completeCalibration(with event: CapturedInputEvent) {
        guard let slot = calibrationSlot else {
            return
        }

        updateBinding(slot: slot) { binding in
            binding.trigger = event.trigger()
        }
        calibrationSlot = nil
        fallbackCalibrationWork?.cancel()
        fallbackCalibrationWork = nil
        lastInputDescription = "Captured \(event.displayName) for \(slot.displayName)"
    }

    private func restartEventTap() {
        eventTap.stop()

        guard settings.isRemappingEnabled || calibrationSlot != nil else {
            eventTapMessage = "Remapping disabled"
            return
        }

        guard permissionSnapshot.eventCaptureReady else {
            eventTapMessage = "Grant Accessibility and Input Monitoring"
            return
        }

        do {
            try eventTap.start { [weak self] type, event in
                self?.handleEventTap(type: type, event: event) ?? .pass
            }
            eventTapMessage = "Event tap active"
        } catch {
            eventTapMessage = error.localizedDescription
            AppLog.events.error("Event tap failed: \(error.localizedDescription)")
        }
    }

    private func updateBinding(slot: BindingSlot, mutate: (inout SideButtonBinding) -> Void) {
        updateSettings { settings in
            settings = settings.normalized()
            guard let index = settings.bindings.firstIndex(where: { $0.id == slot }) else {
                return
            }
            mutate(&settings.bindings[index])
        }
    }

    private func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        var copy = settings
        mutate(&copy)
        copy = copy.normalized()
        settings = copy
        store.save(copy)
        hidMonitor.updateMatcher(copy.selectedDevice)
    }
}
