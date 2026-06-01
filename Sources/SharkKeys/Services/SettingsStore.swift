import Foundation
import SharkKeysCore

final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "SharkKeys.Settings.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> AppSettings {
        guard let data = defaults.data(forKey: key) else {
            return .defaults
        }

        do {
            return try decoder.decode(AppSettings.self, from: data).normalized()
        } catch {
            SharkLog.app.error("Failed to decode settings: \(error.localizedDescription)")
            return .defaults
        }
    }

    func save(_ settings: AppSettings) {
        do {
            let data = try encoder.encode(settings.normalized())
            defaults.set(data, forKey: key)
        } catch {
            SharkLog.app.error("Failed to encode settings: \(error.localizedDescription)")
        }
    }
}
