import Foundation

public struct BindingResolver: Sendable {
    public var settings: AppSettings

    public init(settings: AppSettings) {
        self.settings = settings.normalized()
    }

    public func action(for event: CapturedInputEvent) -> ShortcutAction? {
        guard settings.isRemappingEnabled else {
            return nil
        }

        return settings.bindings.first { binding in
            guard binding.isEnabled, let trigger = binding.trigger else {
                return false
            }
            return trigger.matches(event, fallbackDevice: settings.selectedDevice)
        }?.action
    }
}
