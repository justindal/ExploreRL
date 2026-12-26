import SwiftUI

struct LiveViewRows: View {
    let viewModel: RunSettingsViewModel

    private static let unlimited = 121.0

    var body: some View {
        RunSettingsGroup(title: "While training") {
            SettingsToggle(title: "Live view", isOn: isOn)
            if viewModel.config.renderDuringTraining {
                VStack(alignment: .leading, spacing: 8) {
                    SettingValueHeader(title: "Speed", value: speedText)
                    SettingSlider(
                        title: "Speed", valueText: speedText, position: position,
                        onMove: move, onEditing: { viewModel.isAdjusting = $0 })
                }
                .padding(.vertical, 14)
            }
        }
        .animation(.snappy(duration: 0.25), value: viewModel.config.renderDuringTraining)
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { viewModel.config.renderDuringTraining },
            set: { value in viewModel.edit { $0.renderDuringTraining = value } })
    }

    private var speedText: String {
        viewModel.config.renderFPS <= 0 ? "Unlimited" : "\(viewModel.config.renderFPS) fps"
    }

    private var position: Double {
        let speed = viewModel.config.renderFPS <= 0
            ? Self.unlimited : Double(min(120, viewModel.config.renderFPS))
        return (speed - 1) / (Self.unlimited - 1)
    }

    private func move(to position: Double) {
        let speed = Int((1 + position * (Self.unlimited - 1)).rounded())
        viewModel.edit { $0.renderFPS = speed >= Int(Self.unlimited) ? 0 : max(1, speed) }
    }
}
