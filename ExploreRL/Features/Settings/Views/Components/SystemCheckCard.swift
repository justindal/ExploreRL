import SwiftUI

struct SystemCheckCard: View {
    let info: DeviceInfo
    let speed: TrainingSpeed?
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(condition.title)
                        .font(.app(.title2).bold())
                    Text(condition.detail)
                        .font(.app(.subheadline).weight(.medium))
                        .opacity(0.8)
                }
                .padding(.trailing, dynamicTypeSize.isAccessibilitySize ? 0 : 120)
                Spacer(minLength: 36)
                facts
            }
            .foregroundStyle(.white)
            .multilineTextAlignment(.leading)
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: 204, alignment: .leading)
            .background(alignment: .topTrailing) {
                if !dynamicTypeSize.isAccessibilitySize {
                    ChipArt()
                        .frame(width: 130, height: 140)
                }
            }
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x0D1230), Color(hex: 0x24306B)], startPoint: .top,
                    endPoint: .bottom)
            )
            .clipShape(.rect(cornerRadius: 26, style: .continuous))
            .contentShape(.rect(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens System Check")
    }

    private var facts: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            fact("Cart Pole", speed?.measuredDuration.roughDuration ?? "Not timed")
            fact("Temperature", info.thermalState)
            fact("Low Power", info.lowPowerMode ? "On" : "Off")
        }
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.app(.footnote))
                .opacity(0.7)
            Text(value)
                .font(.app(.headline))
                .monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var condition: DeviceCondition {
        DeviceCondition(info: info, device: DeviceKind.current.rawValue)
    }
}
