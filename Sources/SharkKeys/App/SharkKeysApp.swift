import SwiftUI

@main
struct SharkKeysApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller = AppController()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(controller: controller)
                .task {
                    controller.start()
                }
        } label: {
            Label("SharkKeys", systemImage: "keyboard")
        }
        .menuBarExtraStyle(.menu)

        WindowGroup("SharkKeys Settings", id: "settings") {
            SettingsWindowView(controller: controller)
                .task {
                    controller.start()
                }
        }
        .windowResizability(.contentSize)
    }
}
