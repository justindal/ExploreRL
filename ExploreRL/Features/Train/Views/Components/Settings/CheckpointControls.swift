import SwiftUI

struct CheckpointControls: View {
    let settings: CheckpointSettings
    let totalTimesteps: Int
    let onChange: ((inout CheckpointSettings) -> Void) -> Void

    var body: some View {
        SettingsRowGroup {
            SettingFlagRow(title: "Checkpoints", detail: detail, isOn: isOn)
            if settings.isOn {
                Menu {
                    Picker("Save every", selection: count) {
                        ForEach(CheckpointSettings.counts, id: \.self) { count in
                            Text(title(count)).tag(count)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    SettingsRowLabel(
                        title: "Save every", value: title(settings.count), accessory: .menu)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppColor.ink)
            }
        }
        .animation(.snappy(duration: 0.25), value: settings.isOn)
    }

    private var detail: String {
        "Keeps points of the run that you can go back to, and always the best one. They stay on this \(DeviceKind.current.rawValue)."
    }

    private func title(_ count: Int) -> String {
        let interval = CheckpointSettings(isOn: true, count: count)
            .interval(totalTimesteps: totalTimesteps)
        return "\(interval.formatted()) steps"
    }

    private var isOn: Binding<Bool> {
        Binding(get: { settings.isOn }, set: { value in onChange { $0.isOn = value } })
    }

    private var count: Binding<Int> {
        Binding(get: { settings.count }, set: { value in onChange { $0.count = value } })
    }
}
