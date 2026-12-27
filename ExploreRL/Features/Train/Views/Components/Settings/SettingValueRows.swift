import SwiftUI

struct SettingNumberRow: View {
    let title: String
    let detail: String?
    let format: RunSettingControl.NumberFormat
    let value: Double
    let isChanged: Bool
    var warning: String?
    let onChange: (Double) -> Void
    @State private var draggedRange: ClosedRange<Double>?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text(title)
                    .foregroundStyle(AppColor.ink)
                    .layoutPriority(1)
                SettingNumberField(
                    title: title, value: value, style: format.style,
                    showsAlternateText: !format.isWhole, onCommit: onChange
                )
                .fontWeight(isChanged ? .semibold : .regular)
                .foregroundStyle(isChanged ? AppColor.brand : AppColor.secondaryInk)
            }
            if let range = draggedRange ?? format.sliderRange(including: value) {
                SettingSlider(
                    title: title, valueText: format.style.text(value),
                    position: format.scale.position(of: value, in: range),
                    onMove: { onChange(format.scale.value(at: $0, in: range)) },
                    onEditing: { draggedRange = $0 ? range : nil })
            }
            if let warning {
                Text(warning)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.declining)
                    .fixedSize(horizontal: false, vertical: true)
            }
            SettingDetail(text: detail)
        }
        .padding(.vertical, 14)
    }
}

struct SettingFlagRow: View {
    let title: String
    let detail: String?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .foregroundStyle(AppColor.ink)
                SettingDetail(text: detail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .tint(AppColor.brand)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
    }
}

struct SettingChoiceRow: View {
    let title: String
    let detail: String?
    let options: [String]
    let isChanged: Bool
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if options.count > 1 {
                Menu {
                    Picker(title, selection: $selection) {
                        ForEach(options, id: \.self) { option in
                            Text(RunSettingControl.optionTitle(option)).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    SettingsRowLabel(
                        title: title, value: value, accessory: .menu, isEmphasized: isChanged)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppColor.ink)
            } else {
                SettingsRowLabel(title: title, value: value, accessory: .none)
                    .foregroundStyle(AppColor.ink)
            }
            if detail != nil {
                SettingDetail(text: detail)
                    .padding(.bottom, 14)
            }
        }
    }

    private var value: String { RunSettingControl.optionTitle(selection) }
}

struct SettingTextRow: View {
    let title: String
    let detail: String?
    let prompt: String
    let message: String?
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Text(title)
                    .foregroundStyle(AppColor.ink)
                    .layoutPriority(1)
                TextField(title, text: $text, prompt: Text(prompt))
                    .textFieldStyle(.plain)
                    .labelsHidden()
                    .accessibilityLabel(title)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .foregroundStyle(message == nil ? AppColor.secondaryInk : AppColor.declining)
                    .submitLabel(.done)
                    .autocorrectionDisabled()
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.numbersAndPunctuation)
                    #endif
            }
            if let message {
                Text(message)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.declining)
            }
            SettingDetail(text: detail)
        }
        .padding(.vertical, 14)
    }
}

struct SettingDetail: View {
    let text: String?

    var body: some View {
        if let text {
            Text(text)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
