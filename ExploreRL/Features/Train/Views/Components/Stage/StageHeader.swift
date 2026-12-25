import SwiftUI

struct StageHeader<Picture: View, Details: View>: View {
    let poster: EnvironmentPoster
    @ViewBuilder let picture: Picture
    @ViewBuilder let details: Details
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.previewMaximumHeight) private var maximumHeight
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
        VStack(alignment: .leading, spacing: 18) {
            StageBanner(poster: poster) { picture }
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
                .padding(.bottom, 10)
            Spacer(minLength: 0)
            StageBanner(poster: poster, hangsFromCorner: true) { picture }
                .environment(\.stageFillsWidth, false)
                .environment(\.previewMaximumHeight, min(380, maximumHeight))
                .layoutPriority(1)
        }
        .padding(.bottom, 18)
    }
}
