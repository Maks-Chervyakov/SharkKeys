import AppKit
import SideButtonMapperCore
import SwiftUI

struct SettingsWindowView: View {
    @ObservedObject var controller: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            Form {
                statusSection
                behaviorSection
                bindingsSection
            }
            .formStyle(.grouped)
        }
        .padding(24)
        .frame(width: 680)
        .onAppear {
            controller.refreshPermissions()
            controller.refreshLoginItemStatus()
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Side Button Mapper")
                .font(.largeTitle.weight(.semibold))
            Text("External mouse side button remapper")
                .foregroundStyle(.secondary)
        }
    }

    private var statusSection: some View {
        Section("Status") {
            LabeledContent("Device", value: deviceDescription)
            LabeledContent("Accessibility", value: controller.permissionSnapshot.accessibilityGranted ? "Granted" : "Required")
            LabeledContent("Input Monitoring", value: controller.permissionSnapshot.inputMonitoringGranted ? "Granted" : "Required")
            LabeledContent("Event Tap", value: controller.eventTapMessage)
            LabeledContent("Last Input", value: controller.lastInputDescription)

            HStack {
                Button("Request Permissions") {
                    controller.requestPermissions()
                    controller.openPrivacySettings()
                }

                Button("Refresh") {
                    controller.refreshPermissions()
                    controller.refreshLoginItemStatus()
                }
            }
        }
    }

    private var behaviorSection: some View {
        Section("Behavior") {
            Toggle(
                "Enable Remapping",
                isOn: Binding(
                    get: { controller.settings.isRemappingEnabled },
                    set: { controller.setRemappingEnabled($0) }
                )
            )

            Toggle(
                "Suppress Original Events",
                isOn: Binding(
                    get: { controller.settings.suppressOriginalEvents },
                    set: { controller.setSuppressOriginalEvents($0) }
                )
            )

            Toggle(
                "Launch at Login",
                isOn: Binding(
                    get: { controller.loginItemStatus == .enabled },
                    set: { controller.setLaunchAtLogin($0) }
                )
            )

            LabeledContent("Login Item", value: controller.loginItemStatus.displayName)
        }
    }

    private var bindingsSection: some View {
        Section("Bindings") {
            ForEach(BindingSlot.allCases) { slot in
                BindingRowView(slot: slot, controller: controller)

                if slot != BindingSlot.allCases.last {
                    Divider()
                }
            }
        }
    }

    private var deviceDescription: String {
        guard controller.deviceStatus.isConnected else {
            return "No external mouse detected"
        }

        let name = controller.deviceStatus.productName ?? "External mouse"
        let vendor = controller.deviceStatus.vendorID.map { String(format: "0x%04x", $0) } ?? "unknown"
        let product = controller.deviceStatus.productID.map { String(format: "0x%04x", $0) } ?? "unknown"
        let count = controller.deviceStatus.matchingDeviceCount
        return count > 1 ? "\(name) and \(count - 1) more (\(vendor):\(product))" : "\(name) (\(vendor):\(product))"
    }
}
