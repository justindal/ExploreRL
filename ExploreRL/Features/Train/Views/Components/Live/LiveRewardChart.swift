import Charts
import SwiftUI

struct LiveRewardChart: View {
    let curve: RewardCurve
    let goal: Double?
    let poster: EnvironmentPoster

    var body: some View {
        let goal = goal.flatMap { curve.isWithinReach($0) ? $0 : nil }
        let steps = horizontalRange
        let values = averageRange(including: goal)
        VStack(alignment: .leading, spacing: 8) {
            AnimatedChartScale(x: steps, y: values, containing: curve.average, goal: goal) { x, y in
                Chart {
                    ForEach(curve.average) { point in
                        AreaMark(
                            x: .value("Step", point.step),
                            yStart: .value("Floor", y.lowerBound),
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
                .chartXScale(domain: x)
                .chartYScale(domain: y)
            }
            .animation(.smooth, value: values)
            .animation(.smooth, value: steps)
            Text("Average over the last 100 episodes")
                .font(.app(.caption).weight(.medium))
                .foregroundStyle(poster.ink.opacity(0.8))
        }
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
