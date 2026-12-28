import SwiftUI

struct RunSettingsGroup<Content: View>: View {
    let title: String
    var icon: String? = nil
    var fill = AppColor.surface
    @ViewBuilder let content: Content
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        VStack(alignment: .leading, spacing: usesPosters ? 14 : 6) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(AppColor.ink)
                        .accessibilityHidden(true)
                }
                SettingsHeading(title: title)
            }
            .padding(.horizontal, 8)
            SettingsRowGroup { content }
                .runSettingsCard(fill: fill)
        }
    }
}

struct RunSettingsCard: ViewModifier {
    var fill = AppColor.surface
    @Environment(\.usesPosters) private var usesPosters

    func body(content: Content) -> some View {
        content
            .padding(.vertical, usesPosters ? 4 : 0)
            .padding(.horizontal, usesPosters ? 22 : 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(usesPosters ? fill : .clear, in: .rect(cornerRadius: 26, style: .continuous))
            .outlined(in: .rect(cornerRadius: 26, style: .continuous), isVisible: usesPosters)
    }
}

extension View {
    func runSettingsCard(fill: Color = AppColor.surface) -> some View {
        modifier(RunSettingsCard(fill: fill))
    }
}
