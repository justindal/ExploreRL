import SwiftUI

struct LiveViewControls: View {
    let config: TrainingConfig
    let onChange: ((inout TrainingConfig) -> Void) -> Void
    var onAdjusting: (Bool) -> Void = { _ in }

    private static let unlimited = 121.0

    var body: some View {
        SettingsRowGroup {
            SettingsToggle(title: "Live view", isOn: isOn)
            if config.renderDuringTraining {
                VStack(alignment: .leading, spacing: 8) {
                    SettingValueHeader(title: "Speed", value: speedText)
                    SettingSlider(
                        title: "Speed", valueText: speedText, position: position,
                        onMove: move, onEditing: onAdjusting)
                }
                .padding(.vertical, 14)
            }
        }
        .animation(.snappy(duration: 0.25), value: config.renderDuringTraining)
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { config.renderDuringTraining },
            set: { value in onChange { $0.renderDuringTraining = value } })
    }

    private var speedText: String { LiveViewSpeed.title(config.renderFPS) }

    private var position: Double {
        let speed = config.renderFPS <= 0 ? Self.unlimited : Double(min(120, config.renderFPS))
        return (speed - 1) / (Self.unlimited - 1)
    }

    private func move(to position: Double) {
        let speed = Int((1 + position * (Self.unlimited - 1)).rounded())
        onChange { $0.renderFPS = speed >= Int(Self.unlimited) ? 0 : max(1, speed) }
    }
}
