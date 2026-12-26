import SwiftUI

struct FoldedChartButton: View {
    let poster: EnvironmentPoster
    @AppStorage(AppPreferenceKeys.showsChartWhenFolded) private var showsChart = false

    var body: some View {
        Button(
            showsChart ? "Hide the reward chart" : "Show the reward chart",
            systemImage: LiveHeroContent.chart.symbol
        ) {
            showsChart.toggle()
        }
        .labelStyle(.iconOnly)
        .font(.app(.footnote).weight(.semibold))
        .foregroundStyle(showsChart ? poster.background : poster.ink)
        .frame(width: 44, height: 30)
        .background(showsChart ? poster.ink : .clear, in: .capsule)
        .padding(3)
        .background(poster.ink.opacity(0.14), in: .capsule)
        .contentShape(.rect.inset(by: -4))
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
