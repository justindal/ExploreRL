import SwiftUI

struct LiveViewControls: View {
    @Binding var isOn: Bool
    @Binding var speed: Int
    var onAdjusting: (Bool) -> Void = { _ in }

    private static let unlimited = 121.0

    var body: some View {
        SettingsRowGroup {
            SettingsToggle(title: "Live view", isOn: $isOn)
            if isOn {
                VStack(alignment: .leading, spacing: 8) {
                    SettingValueHeader(title: "Speed", value: speedText)
                    SettingSlider(
                        title: "Speed", valueText: speedText, position: position,
                        onMove: move, onEditing: onAdjusting)
                }
                .padding(.vertical, 14)
            }
        }
        .animation(.snappy(duration: 0.25), value: isOn)
    }

    private var speedText: String { LiveViewSpeed.title(speed) }

    private var position: Double {
        let value = speed <= 0 ? Self.unlimited : Double(min(120, speed))
        return (value - 1) / (Self.unlimited - 1)
    }

    private func move(to position: Double) {
        let value = Int((1 + position * (Self.unlimited - 1)).rounded())
        speed = value >= Int(Self.unlimited) ? 0 : max(1, value)
    }
}
