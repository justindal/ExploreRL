import SwiftUI

struct SimplifiedComparison: View {
    let viewModel: AgentComparisonViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                ComparisonHeader(environmentID: viewModel.environmentID)
                ComparisonChartSection(viewModel: viewModel, chartHeight: 200)
                ComparisonDetails(viewModel: viewModel)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .background(AppColor.paper)
    }
}
