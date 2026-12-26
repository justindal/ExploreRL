import SwiftUI

struct ComparisonChartSection: View {
    let viewModel: AgentComparisonViewModel
    var chartHeight: CGFloat = 220
    @State private var selectedStep: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Average reward")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(selectedStep.map { "At \($0.formatted()) steps" } ?? "At the end of each run")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
            }
            ComparisonLegend(
                names: viewModel.names, curves: viewModel.curves, selectedStep: selectedStep)
            chart
                .frame(height: chartHeight)
            ForEach(viewModel.notices, id: \.self) { SessionNotice(message: $0) }
        }
    }

    @ViewBuilder
    private var chart: some View {
        if let curves = viewModel.curves {
            if curves.first.points.isEmpty && curves.second.points.isEmpty {
                ContentUnavailableView(
                    "No Rewards to Compare", systemImage: "chart.line.uptrend.xyaxis")
            } else {
                ComparisonChart(
                    curves: curves, names: viewModel.names, selectedStep: $selectedStep
                )
                .transition(.opacity)
            }
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
