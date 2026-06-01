import Foundation
import SideButtonMapperCore

final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "SideButtonMapper.Settings.v1"
    private let legacyKey = "SharkKeys.Settings.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> AppSettings {
        guard let data = defaults.data(forKey: key) ?? defaults.data(forKey: legacyKey) else {
            return .defaults
        }

        do {
            let settings = try decoder.decode(AppSettings.self, from: data).normalized()
            save(settings)
            return settings
        } catch {
            AppLog.app.error("Failed to decode settings: \(error.localizedDescription)")
            return .defaults
        }
    }

    func save(_ settings: AppSettings) {
        do {
            let data = try encoder.encode(settings.normalized())
            defaults.set(data, forKey: key)
        } catch {
            AppLog.app.error("Failed to encode settings: \(error.localizedDescription)")
        }
    }
}
