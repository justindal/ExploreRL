import SwiftUI

struct SidebarTabRow: View {
    let tab: AppTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: tab.symbol)
                    .font(.app(.body).weight(.medium))
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text(tab.rawValue)
                    .font(.app(.body).weight(.medium))
                Spacer(minLength: 0)
            }
            .foregroundStyle(isSelected ? AppColor.paper : AppColor.ink)
        }
        .buttonStyle(SidebarRowButtonStyle(fill: isSelected ? AppColor.prominentFill : nil))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
