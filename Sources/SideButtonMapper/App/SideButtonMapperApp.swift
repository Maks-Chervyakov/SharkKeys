import SwiftUI

@main
struct SideButtonMapperApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller = AppController()

    var body: some Scene {
        MenuBarExtra {
            MenuBarContentView(controller: controller)
                .task {
                    controller.start()
                }
        } label: {
            Label("Side Button Mapper", systemImage: "keyboard")
        }
        .menuBarExtraStyle(.menu)

        WindowGroup("Side Button Mapper Settings", id: "settings") {
            SettingsWindowView(controller: controller)
                .task {
                    controller.start()
                }
        }
        .windowResizability(.contentSize)
    }
}
