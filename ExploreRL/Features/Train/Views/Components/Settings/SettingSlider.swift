import SwiftUI

struct SettingSlider: View {
    let title: String
    let valueText: String
    let position: Double
    let onMove: (Double) -> Void
    var onEditing: (Bool) -> Void = { _ in }
    @State private var dragged: Double?

    var body: some View {
        Slider(value: binding, in: 0...1) {
            Text(title)
        } onEditingChanged: { isEditing in
            if !isEditing { dragged = nil }
            onEditing(isEditing)
        }
        .labelsHidden()
        .tint(AppColor.brand)
        .accessibilityValue(valueText)
    }

    private var binding: Binding<Double> {
        Binding(
            get: { dragged ?? position },
            set: { value in
                dragged = value
                onMove(value)
            })
    }
}

struct SettingValueHeader: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(AppColor.ink)
            Spacer(minLength: 8)
            Text(value)
                .foregroundStyle(AppColor.secondaryInk)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
