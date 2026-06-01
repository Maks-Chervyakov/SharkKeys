import SideButtonMapperCore
import SwiftUI

struct BindingRowView: View {
    let slot: BindingSlot
    @ObservedObject var controller: AppController

    var body: some View {
        let binding = controller.binding(for: slot)
        let isCalibrating = controller.calibrationSlot == slot

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(slot.displayName)
                    .font(.headline)

                Spacer()

                Toggle(
                    "Enabled",
                    isOn: Binding(
                        get: { binding.isEnabled },
                        set: { controller.setBindingEnabled(slot: slot, enabled: $0) }
                    )
                )
                .toggleStyle(.switch)
            }

            LabeledContent("Trigger", value: binding.trigger?.displayName ?? "Not calibrated")
            LabeledContent("Device", value: binding.trigger?.deviceDisplayName ?? "Captured during calibration")

            Picker(
                "Action",
                selection: Binding(
                    get: { binding.action.kind },
                    set: { controller.setActionKind(slot: slot, kind: $0) }
                )
            ) {
                ForEach(ShortcutActionKind.allCases) { kind in
                    Text(kind.displayName).tag(kind)
                }
            }
            .pickerStyle(.menu)

            if binding.action.kind == .customHotkey {
                CustomHotkeyEditor(slot: slot, hotkey: binding.action.customHotkey ?? Hotkey.copy, controller: controller)
            }

            HStack {
                Button(isCalibrating ? "Waiting for Input" : "Calibrate") {
                    controller.beginCalibration(slot: slot)
                }
                .disabled(isCalibrating)

                if isCalibrating {
                    Button("Cancel") {
                        controller.cancelCalibration()
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

private struct CustomHotkeyEditor: View {
    let slot: BindingSlot
    let hotkey: Hotkey
    @ObservedObject var controller: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(
                "Key Code",
                value: Binding(
                    get: { Int(hotkey.keyCode) },
                    set: { controller.setCustomKeyCode(slot: slot, keyCode: UInt16(clamping: $0)) }
                ),
                format: .number
            )
            .frame(width: 120)

            HStack {
                ForEach(HotkeyModifier.allCases, id: \.self) { modifier in
                    Toggle(
                        modifier.displayName,
                        isOn: Binding(
                            get: { hotkey.modifiers.contains(modifier) },
                            set: { controller.setCustomModifier(slot: slot, modifier: modifier, enabled: $0) }
                        )
                    )
                    .toggleStyle(.checkbox)
                }
            }
        }
    }
}
