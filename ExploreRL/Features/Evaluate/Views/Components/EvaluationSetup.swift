import SwiftUI

struct EvaluationSetup: View {
    @Binding var episodes: Int
    @Binding var rendersLive: Bool
    @Binding var speed: Int
    @Environment(\.usesPosters) private var usesPosters

    private static let limits = 1...100

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                heading
                SettingSlider(
                    title: "Episodes", valueText: episodes.formatted(), position: position,
                    onMove: move)
                HStack {
                    Text(Self.limits.lowerBound, format: .number)
                    Spacer()
                    Text(Self.limits.upperBound, format: .number)
                }
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .monospacedDigit()
                .accessibilityHidden(true)
            }
            .padding(.vertical, 14)
            .runSettingsCard()
            LiveViewControls(isOn: $rendersLive, speed: $speed)
                .runSettingsCard()
        }
    }

    @ViewBuilder
    private var heading: some View {
        if usesPosters {
            VStack(alignment: .leading, spacing: 0) {
                Text("Episodes")
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                field(alignment: .leading)
                    .font(.system(size: 44, weight: .bold))
            }
        } else {
            HStack {
                Text("Episodes")
                    .layoutPriority(1)
                field(alignment: .trailing)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(AppColor.ink)
        }
    }

    private func field(alignment: TextAlignment) -> some View {
        SettingNumberField(
            title: "Episodes", value: Double(episodes), alignment: alignment, onCommit: set
        )
        .foregroundStyle(AppColor.ink)
    }

    private var position: Double {
        Double(episodes - Self.limits.lowerBound) / Double(Self.limits.count - 1)
    }

    private func move(to position: Double) {
        set(Double(Self.limits.lowerBound) + position * Double(Self.limits.count - 1))
    }

    private func set(_ value: Double) {
        let bounds = Double(Self.limits.lowerBound)...Double(Self.limits.upperBound)
        episodes = Int(min(max(value, bounds.lowerBound), bounds.upperBound).rounded())
    }
}
