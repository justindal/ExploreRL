import SwiftUI

struct LiveHeroToggle: View {
    let poster: EnvironmentPoster
    @AppStorage(AppPreferenceKeys.liveHeroContent) private var content = LiveHeroContent.environment

    var body: some View {
        HStack(spacing: 0) {
            ForEach(LiveHeroContent.allCases) { option in
                Button(option.title, systemImage: option.symbol) {
                    withAnimation(.smooth(duration: 0.25)) { content = option }
                }
                .foregroundStyle(option == content ? poster.background : poster.ink)
                .frame(width: 44, height: 30)
                .background(option == content ? poster.ink : .clear, in: .capsule)
                .contentShape(.rect.inset(by: -7))
                .accessibilityAddTraits(option == content ? .isSelected : [])
            }
        }
        .labelStyle(.iconOnly)
        .font(.app(.footnote).weight(.semibold))
        .buttonStyle(.plain)
        .padding(3)
        .background(poster.ink.opacity(0.14), in: .capsule)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
