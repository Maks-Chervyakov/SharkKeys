import Foundation
import ServiceManagement

enum LoginItemStatus: Equatable {
    case enabled
    case disabled
    case requiresApproval
    case unavailable(String)

    var displayName: String {
        switch self {
        case .enabled: return "Enabled"
        case .disabled: return "Disabled"
        case .requiresApproval: return "Requires Approval"
        case .unavailable(let message): return message
        }
    }
}

enum LoginItemService {
    static func status() -> LoginItemStatus {
        if #available(macOS 13.0, *) {
            switch SMAppService.mainApp.status {
            case .enabled:
                return .enabled
            case .notRegistered:
                return .disabled
            case .requiresApproval:
                return .requiresApproval
            case .notFound:
                return .unavailable("Bundle not found")
            @unknown default:
                return .unavailable("Unknown")
            }
        }

        return .unavailable("Requires macOS 13+")
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard #available(macOS 13.0, *) else {
            throw LoginItemError.unsupportedSystem
        }

        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

enum LoginItemError: LocalizedError {
    case unsupportedSystem

    var errorDescription: String? {
        switch self {
        case .unsupportedSystem:
            return "Launch at login requires macOS 13 or newer."
        }
    }
}
