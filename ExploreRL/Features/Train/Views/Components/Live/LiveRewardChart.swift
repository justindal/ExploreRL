import Charts
import SwiftUI

struct LiveRewardChart: View {
    let curve: RewardCurve
    let goal: Double?
    let poster: EnvironmentPoster

    var body: some View {
        let goal = goal.flatMap { curve.isWithinReach($0) ? $0 : nil }
        let range = averageRange(including: goal)
        VStack(alignment: .leading, spacing: 8) {
            Text("Average over the last 100 episodes")
                .font(.app(.caption).weight(.medium))
                .foregroundStyle(poster.ink.opacity(0.8))
            Chart {
                ForEach(curve.average) { point in
                    AreaMark(
                        x: .value("Step", point.step),
                        yStart: .value("Floor", range.lowerBound),
                        yEnd: .value("Average", point.value)
                    )
                    .foregroundStyle(
                        .linearGradient(
                            colors: [poster.ink.opacity(0.22), poster.ink.opacity(0)],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .accessibilityHidden(true)

                    LineMark(x: .value("Step", point.step), y: .value("Average", point.value))
                        .foregroundStyle(poster.ink)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                }
                if let goal {
                    RuleMark(y: .value("Goal", goal))
                        .foregroundStyle(poster.ink.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 5]))
                }
                if let last = curve.average.last {
                    PointMark(x: .value("Step", last.step), y: .value("Average", last.value))
                        .symbolSize(110)
                        .foregroundStyle(poster.signal)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXScale(domain: horizontalRange)
            .chartYScale(domain: range)
            .animation(.smooth, value: range)
            .animation(.smooth, value: horizontalRange)
        }
        .padding(16)
        .background(poster.ink.opacity(0.08), in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func averageRange(including goal: Double?) -> ClosedRange<Double> {
        let values = curve.average.map(\.value) + [goal].compactMap(\.self)
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        return ChartScale.values(covering: low, high)
    }

    private var horizontalRange: ClosedRange<Double> {
        let first = Double(curve.average.first?.step ?? 0)
        let last = Double(curve.average.last?.step ?? 1)
        return ChartScale.growingSteps(from: first, to: last)
    }
}
