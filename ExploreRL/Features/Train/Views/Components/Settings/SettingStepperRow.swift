import SwiftUI

struct SettingStepperRow: View {
    let title: String
    let value: Int
    let previous: Int?
    let next: Int?
    let onChange: (Int) -> Void
    var onEntry: ((Double) -> Void)?
    @ScaledMetric(relativeTo: .body) private var valueWidth = 58

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(AppColor.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                button("minus", label: "Decrease \(title)", target: previous)
                number
                    .fontWeight(.semibold)
                    .foregroundStyle(AppColor.ink)
                    .frame(width: valueWidth)
                button("plus", label: "Increase \(title)", target: next)
            }
            .background(AppColor.ink.opacity(0.08), in: .capsule)
        }
        .padding(.vertical, 8)
        .frame(minHeight: 56)
    }

    @ViewBuilder
    private var number: some View {
        if let onEntry {
            SettingNumberField(
                title: title, value: Double(value), alignment: .center, onCommit: onEntry)
        } else {
            Text(value, format: .number)
                .monospacedDigit()
                .accessibilityLabel(title)
                .accessibilityValue(value.formatted())
        }
    }

    private func button(_ icon: String, label: String, target: Int?) -> some View {
        Button {
            if let target { onChange(target) }
        } label: {
            Image(systemName: icon)
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(AppColor.ink.opacity(target == nil ? 0.3 : 1))
                .frame(width: 44, height: 40)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(target == nil)
        .accessibilityLabel(label)
    }
}
