import SwiftUI

struct WideComparison: View {
    let viewModel: AgentComparisonViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ComparisonHeader(environmentID: viewModel.environmentID)
                ComparisonChartSection(viewModel: viewModel, chartHeight: 320)
                    .surfacePanel()
                Group(subviews: ComparisonDetails(viewModel: viewModel)) { sections in
                    ForEach(sections) { $0.surfacePanel() }
                }
            }
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .background(AppColor.paper)
    }
}
