import SwiftUI

struct TrainingMetricCard: View {
    let metric: ChartMetric
    let state: TrainingState
    let onOpen: () -> Void

    var body: some View {
        let trend = MetricTrend(
            values: metric.series(in: state).values, averages: metric.showsAverage)
        let value = trend.latest.map(ChartMetric.formatted) ?? "—"
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 4) {
                Text(metric.title)
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                Text(value)
                    .font(.app(.title3).weight(.semibold))
                    .foregroundStyle(AppColor.ink)
                    .monospacedDigit()
                MetricSparkline(trend: trend)
                    .frame(height: 44)
                    .padding(.top, 6)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface, in: .rect(cornerRadius: 22, style: .continuous))
            .contentShape(.rect(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.title)
        .accessibilityValue(value)
        .accessibilityHint("Opens the full chart")
        .accessibilityAddTraits(.isButton)
    }
}
