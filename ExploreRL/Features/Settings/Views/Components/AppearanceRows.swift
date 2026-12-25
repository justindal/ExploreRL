import SwiftUI

struct AppearanceRows: View {
    var emphasized = false
    @AppStorage(AppPreferenceKeys.theme) private var theme = AppTheme.system
    @AppStorage(AppPreferenceKeys.showsTabLabels) private var showsTabLabels = true

    var body: some View {
        SettingsRowGroup {
            SettingsThemeRow(theme: $theme, emphasized: emphasized)
            if DeviceKind.current == .phone {
                SettingsToggle(
                    title: "Show tab labels",
                    detail: emphasized ? "Names under the icons in the tab bar" : nil,
                    isOn: $showsTabLabels)
            }
        }
    }
}

struct AppearanceStylePicker: View {
    @AppStorage(AppPreferenceKeys.interfaceStyle) private var style = InterfaceStyle.posters

    var body: some View {
        VStack(spacing: 8) {
            InterfaceStylePicker(selection: $style)
            Text("Changes every page in the app.")
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SettingsThemeRow: View {
    @Binding var theme: AppTheme
    let emphasized: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text("Theme")
                .fontWeight(emphasized ? .semibold : .regular)
                .foregroundStyle(AppColor.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Picker("Theme", selection: $theme) {
                ForEach(AppTheme.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
        .padding(.vertical, 10)
        .frame(minHeight: 52)
    }
}
