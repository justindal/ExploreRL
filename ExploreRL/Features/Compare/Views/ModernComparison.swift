import SwiftUI

struct ModernComparison: View {
    let viewModel: AgentComparisonViewModel
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        StagePage(poster: poster) {
            header
        } sheet: {
            VStack(alignment: .leading, spacing: 32) {
                ComparisonChartSection(viewModel: viewModel)
                ComparisonDetails(viewModel: viewModel)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        } title: { scroll in
            StageNavigationText(poster: poster, title: title, scroll: scroll)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.app(.largeTitle).bold())
                Text("Two agents compared")
                    .font(.app(.subheadline).weight(.medium))
                    .opacity(0.85)
            }
            .foregroundStyle(poster.ink)
            .padding(.horizontal, 24)
            .accessibilityElement(children: .combine)
            .stageTitle()

            EnvironmentPosterArt(poster: poster)
                .frame(height: 200)
                .padding(.bottom, -36)
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var title: String {
        environmentTitles[viewModel.environmentID] ?? viewModel.environmentID
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: viewModel.environmentID)
    }
}
