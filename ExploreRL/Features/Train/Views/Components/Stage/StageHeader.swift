import SwiftUI

struct StageHeader<Picture: View, Details: View>: View {
    let poster: EnvironmentPoster
    var isFolded = false
    @ViewBuilder let picture: Picture
    @ViewBuilder let details: Details
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.previewMaximumHeight) private var maximumHeight
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if allowsSideBySide {
                sideBySide
                    .frame(minWidth: 728)
            }
            stacked
        }
        .foregroundStyle(poster.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var allowsSideBySide: Bool {
        (horizontalSizeClass == .regular || verticalSizeClass == .compact)
            && !dynamicTypeSize.isAccessibilitySize
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            StageBanner(poster: poster) { picture }
                .padding(.horizontal, StageCard.margin)
                .padding(.top, StageCard.topGap)
                .modifier(StageFold(amount: isFolded ? 1 : 0, spacing: 18, foldedSpacing: 12))
                .animation(foldAnimation, value: isFolded)
            details
                .padding(.horizontal, 24)
        }
        .padding(.bottom, 18)
    }

    private var sideBySide: some View {
        HStack(alignment: .bottom, spacing: 32) {
            details
                .frame(minWidth: 280, maxWidth: 440, alignment: .leading)
                .padding(.leading, 32)
                .padding(.top, 12)
                .padding(.bottom, 10)
            Spacer(minLength: 0)
            StageBanner(poster: poster) { picture }
                .padding(.trailing, 24)
                .padding(.top, StageCard.topGap)
                .environment(\.stageFillsWidth, false)
                .environment(\.previewMaximumHeight, min(380, maximumHeight))
                .modifier(StageFold(amount: isFolded ? 1 : 0))
                .animation(foldAnimation, value: isFolded)
                .layoutPriority(1)
        }
        .padding(.bottom, 18)
    }

    private var foldAnimation: Animation? { reducesMotion ? nil : .smooth(duration: 0.4) }
}
