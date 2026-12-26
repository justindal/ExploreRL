import SwiftUI

struct SettingsRowGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { rows in
                ForEach(rows) { row in
                    row
                    if row.id != rows.last?.id { Divider() }
                }
            }
        }
    }
}

struct SettingsRowLabel: View {
    enum Accessory {
        case disclosure
        case external
        case menu
        case none
    }

    let title: String
    var value: String? = nil
    var accessory = Accessory.disclosure
    var isEmphasized = false

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .fontWeight(isEmphasized ? .semibold : .regular)
                    .foregroundStyle(isEmphasized ? AppColor.brand : AppColor.secondaryInk)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
            }
            switch accessory {
            case .disclosure: icon("chevron.right")
            case .external: icon("arrow.up.right")
            case .menu: icon("chevron.up.chevron.down")
            case .none: EmptyView()
            }
        }
        .padding(.vertical, 12)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.app(.footnote).weight(.semibold))
            .foregroundStyle(AppColor.secondaryInk)
            .accessibilityHidden(true)
    }
}

struct SettingsRow: View {
    let title: String
    var value: String? = nil
    var accessory = SettingsRowLabel.Accessory.disclosure
    var isEmphasized = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SettingsRowLabel(
                title: title, value: value, accessory: accessory, isEmphasized: isEmphasized)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AppColor.ink)
    }
}

struct SettingsToggle: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .fontWeight(detail != nil && usesPosters ? .semibold : .regular)
                    .foregroundStyle(AppColor.ink)
                if let detail {
                    Text(detail)
                        .font(.app(.footnote))
                        .foregroundStyle(AppColor.secondaryInk)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .tint(AppColor.brand)
        .padding(.vertical, 10)
        .frame(minHeight: 52)
    }
}

struct SettingsHeading: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.app(.title3).bold())
            .foregroundStyle(AppColor.ink)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
