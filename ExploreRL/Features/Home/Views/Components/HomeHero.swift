import SwiftUI

struct HomeHero<Bar: View>: View {
    let headline: HomeHeadline
    let poster: EnvironmentPoster
    var live: LiveRunStage?
    var openRun: (() -> Void)?
    @ViewBuilder let bar: Bar

    var body: some View {
        StageHeader(poster: poster) {
            RunPicture(live: live, poster: poster, open: openRun)
        } details: {
            VStack(alignment: .leading, spacing: 18) {
                summary
                bar
                    .environment(\.colorScheme, poster.usesDarkInk ? .light : .dark)
                    .padding(.horizontal, -8)
            }
        }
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
                showsToggle: live?.showsEnvironment == true, poster: poster)
        }
    }
}
