import SwiftUI

struct TrainingStageCharts: View {
    let state: TrainingState
    let algorithm: AlgorithmType
    let goal: Double?
    var checkpoints: [RunCheckpoint] = []
    var isCompact = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                TrainingRewardPanel(
                    state: state, algorithm: algorithm, goal: goal,
                    chartHeight: isCompact ? 140 : 220, checkpoints: checkpoints,
                    isCompact: isCompact)
                TrainingChartsSection(state: state)
                    .padding(.horizontal, 24)
            }
            .padding(.vertical, isCompact ? 20 : 26)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { AppColor.paper.ignoresSafeArea(edges: .bottom) }
        .mask { sheet.ignoresSafeArea(edges: .bottom) }
    }

    private var sheet: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
    }
}
