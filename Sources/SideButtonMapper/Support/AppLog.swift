import OSLog

enum AppLog {
    static let subsystem = "com.maksim.SideButtonMapper"

    static let app = Logger(subsystem: subsystem, category: "app")
    static let hid = Logger(subsystem: subsystem, category: "hid")
    static let events = Logger(subsystem: subsystem, category: "events")
}
