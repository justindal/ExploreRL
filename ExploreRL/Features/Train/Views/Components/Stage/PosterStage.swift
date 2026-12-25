import SwiftUI

struct PosterStage<Header: View, Sheet: View>: View {
    let poster: EnvironmentPoster
    let title: String
    let activity: String
    let reward: Double?
    let progress: Double
    @ViewBuilder let header: Header
    @ViewBuilder let sheet: Sheet
    @State private var headerHeight = 0.0
    @State private var scroll = StageScrollState()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                    .onGeometryChange(for: Double.self) { $0.size.height } action: {
                        headerHeight = $0
                    }
                    .padding(.bottom, 36)
                    .background {
                        poster.background
                            .padding(.top, -1_000)
                    }
                sheet
                    .padding(.vertical, 26)
                    .background(
                        AppColor.paper,
                        in: .rect(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
                    )
                    .padding(.top, -36)
            }
        }
        .onScrollGeometryChange(for: StageScrollState.self) { [headerHeight] geometry in
            StageScrollState(
                offset: geometry.contentOffset.y + geometry.contentInsets.top,
                headerHeight: headerHeight
            )
        } action: { _, state in
            scroll = state
        }
        .withoutTopEdgeEffect()
        .overlay(alignment: .top) {
            StageNavigationBackground(poster: poster, progress: progress, scroll: scroll)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                if scroll.title > 0 {
                    StageNavigationTitle(
                        poster: poster, title: title, activity: activity, reward: reward,
                        scroll: scroll)
                } else {
                    Text(verbatim: "").accessibilityHidden(true)
                }
            }
        }
        #if os(iOS)
            .toolbarColorScheme(navigationColorScheme, for: .navigationBar)
        #endif
        .background(AppColor.paper)
    }

    private var navigationColorScheme: ColorScheme? {
        guard scroll.sheet <= 0.5 else { return nil }
        return poster.usesDarkInk ? .light : .dark
    }
}
