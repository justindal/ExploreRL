import SwiftUI

struct TrainingChartsSection: View {
    let state: TrainingState
    @State private var selected: ChartMetric?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let metrics = ChartMetric.available(in: state)
        if !metrics.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("All charts")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: minimumCardWidth), spacing: 12)], spacing: 12
                ) {
                    ForEach(metrics) { metric in
                        TrainingMetricCard(metric: metric, state: state) { selected = metric }
                    }
                }
            }
            .sheet(item: $selected) { metric in
                TrainingChartSheet(state: state, metrics: metrics, selected: metric)
            }
        }
    }

    private var minimumCardWidth: CGFloat { dynamicTypeSize.isAccessibilitySize ? 260 : 140 }
}
