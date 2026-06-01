import AppKit
import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var controller: AppController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading) {
            Text(controller.menuStatusText)
            Text(controller.eventTapMessage)

            Divider()

            Toggle(
                "Remapping",
                isOn: Binding(
                    get: { controller.settings.isRemappingEnabled },
                    set: { controller.setRemappingEnabled($0) }
                )
            )

            Button("Settings") {
                openWindow(id: "settings")
                NSApp.activate(ignoringOtherApps: true)
            }

            Button("Request Permissions") {
                controller.requestPermissions()
                controller.openPrivacySettings()
            }

            Divider()

            Button("Quit Side Button Mapper") {
                NSApp.terminate(nil)
            }
        }
    }
}
