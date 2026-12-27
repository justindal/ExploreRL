import Charts
import SwiftUI

struct RewardCurveChart: View {
    let curve: RewardCurve
    let goal: Double?
    var isGrowing = false
    var checkpoints: [Int] = []
    @Binding var selectedStep: Int?

    var body: some View {
        let steps = horizontalRange
        let values = curve.valueRange(including: goal)
        AnimatedChartScale(
            x: steps, y: values, containing: curve.episodes + curve.average, goal: goal
        ) { x, y in
            Chart {
                ForEach(curve.episodes) { point in
                    PointMark(x: .value("Step", point.step), y: .value("Reward", point.value))
                        .symbolSize(9)
                        .foregroundStyle(AppColor.brand.opacity(0.25))
                }
                .accessibilityHidden(true)

                ForEach(curve.average) { point in
                    AreaMark(
                        x: .value("Step", point.step),
                        yStart: .value("Floor", y.lowerBound),
                        yEnd: .value("Average", point.value)
                    )
                    .foregroundStyle(
                        .linearGradient(
                            colors: [AppColor.brand.opacity(0.2), AppColor.brand.opacity(0)],
                            startPoint: .top, endPoint: .bottom)
                    )
                    .accessibilityHidden(true)

                    LineMark(x: .value("Step", point.step), y: .value("Average", point.value))
                        .foregroundStyle(AppColor.brand)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                }

                if let goal {
                    RuleMark(y: .value("Goal", goal))
                        .foregroundStyle(AppColor.ink.opacity(0.35))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 5]))
                        .annotation(position: .top, alignment: .leading) {
                            Text("Goal \(goal.formatted())")
                                .font(.app(.caption).weight(.medium))
                                .foregroundStyle(AppColor.secondaryInk)
                                .padding(.leading, 24)
                        }
                }

                ForEach(curve.marks(at: checkpoints)) { point in
                    PointMark(x: .value("Step", point.step), y: .value("Average", point.value))
                        .symbol {
                            Circle()
                                .fill(AppColor.surface)
                                .stroke(AppColor.brand, lineWidth: 2)
                                .frame(width: 9, height: 9)
                        }
                        .accessibilityLabel("Checkpoint at \(point.step.formatted()) steps")
                }

                if let marker = selectedPoint ?? curve.average.last {
                    PointMark(x: .value("Step", marker.step), y: .value("Average", marker.value))
                        .symbolSize(460)
                        .foregroundStyle(AppColor.brand.opacity(0.16))
                    PointMark(x: .value("Step", marker.step), y: .value("Average", marker.value))
                        .symbolSize(110)
                        .foregroundStyle(AppColor.brand)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXScale(domain: x)
            .chartYScale(domain: y)
            .chartXSelection(value: $selectedStep)
        }
        .animation(.smooth, value: values)
        .animation(.smooth, value: steps)
    }

    private var selectedPoint: RewardCurve.Point? {
        guard let selectedStep else { return nil }
        return checkpoints.contains(selectedStep)
            ? curve.marks(at: [selectedStep]).first : curve.average(near: selectedStep)
    }

    private var horizontalRange: ClosedRange<Double> {
        let first = Double(curve.average.first?.step ?? 0)
        let last = Double(curve.average.last?.step ?? 1)
        if isGrowing || last <= first { return ChartScale.growingSteps(from: first, to: last) }
        return first...(last + (last - first) * 0.12)
    }
}
