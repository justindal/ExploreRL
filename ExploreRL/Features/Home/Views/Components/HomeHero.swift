import SwiftUI

struct HomeHero<Bar: View>: View {
    let headline: HomeHeadline
    let poster: EnvironmentPoster
    var live: LiveRunStage?
    var isRendering = true
    var openRun: (() -> Void)?
    @ViewBuilder let bar: Bar
    @AppStorage(AppPreferenceKeys.showsChartWhenFolded) private var showsChartWhenFolded = false

    var body: some View {
        StageHeader(poster: poster, isFolded: preview.isFolded) {
            RunPicture(live: live, poster: poster, open: openRun)
                .homeRunSource(.hero, cornerRadius: StageCard.cornerRadius)
        } details: {
            VStack(alignment: .leading, spacing: 18) {
                summary
                bar
                    .environment(\.colorScheme, poster.usesDarkInk ? .light : .dark)
                    .padding(.horizontal, -8)
            }
        }
    }

    private var preview: RunPreview {
        RunPreview(
            isRendering: isRendering, isActive: live != nil,
            showsEnvironment: live?.showsEnvironment == true,
            showsChartWhenFolded: showsChartWhenFolded)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(headline.title)
                .font(.app(.title).bold())
                .monospacedDigit()
                .contentTransition(.numericText())
                .stageTitle()
            RunStatusRow(
                text: headline.detail, isLive: headline.isLive,
                control: preview.control, poster: poster)
        }
    }
}
