import Accessibility
import Charts
import SwiftUI

struct ComparisonChart: View {
    let curves: AgentPair<ComparisonCurve>
    let names: AgentPair<String>
    @Binding var selectedStep: Int?

    var body: some View {
        let scale = ComparisonScale(curves)
        Chart {
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                ForEach(curves[slot].points) { point in
                    LineMark(
                        x: .value("Step", point.step), y: .value("Average reward", point.value),
                        series: .value("Agent", names[slot]))
                }
                .foregroundStyle(slot.color)
                .lineStyle(slot.stroke)
            }
            if let selectedStep {
                RuleMark(x: .value("Step", selectedStep))
                    .foregroundStyle(AppColor.ink.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                if let marker = marker(for: slot) {
                    PointMark(
                        x: .value("Step", marker.step), y: .value("Average reward", marker.value)
                    )
                    .symbol(slot.symbol)
                    .symbolSize(110)
                    .foregroundStyle(slot.color)
                }
            }
        }
        .chartLegend(.hidden)
        .chartXScale(domain: scale.steps, range: .plotDimension(endPadding: 10))
        .chartYScale(domain: scale.rewards)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisValueLabel(anchor: .top, collisionResolution: .disabled) {
                    if let step = value.as(Double.self) {
                        label(step.formatted(.number.notation(.compactName)))
                            .fixedSize()
                            .frame(width: 1)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(AppColor.ink.opacity(0.1))
                AxisValueLabel {
                    if let reward = value.as(Double.self) {
                        label(reward.formatted(.number.notation(.compactName)))
                    }
                }
            }
        }
        .chartXSelection(value: $selectedStep)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Average reward over training steps")
        .accessibilityValue(summary)
        .accessibilityChartDescriptor(
            ComparisonChartDescriptor(curves: curves, names: names, scale: scale))
    }

    private func marker(for slot: AgentSlot) -> RewardCurve.Point? {
        guard let selectedStep else { return curves[slot].points.last }
        return curves[slot].point(near: selectedStep)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.app(.caption))
            .foregroundStyle(AppColor.secondaryInk)
            .monospacedDigit()
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var summary: String {
        AgentSlot.allCases.map { slot in
            guard let first = curves[slot].points.first, let last = curves[slot].points.last else {
                return "\(names[slot]) has no line."
            }
            return
                "\(names[slot]), \(slot.lineDescription.lowercased()), goes from \(first.value.rewardText) to \(last.value.rewardText) in \(last.step.formatted()) steps."
        }
        .joined(separator: " ")
    }
}

private struct ComparisonChartDescriptor: AXChartDescriptorRepresentable {
    let curves: AgentPair<ComparisonCurve>
    let names: AgentPair<String>
    let scale: ComparisonScale

    func makeChartDescriptor() -> AXChartDescriptor {
        AXChartDescriptor(
            title: "Average reward over training steps", summary: nil,
            xAxis: AXNumericDataAxisDescriptor(
                title: "Step", range: scale.steps, gridlinePositions: []
            ) { "\(Int($0).formatted()) steps" },
            yAxis: AXNumericDataAxisDescriptor(
                title: "Average reward", range: scale.rewards, gridlinePositions: []
            ) { $0.rewardText },
            additionalAxes: [],
            series: AgentSlot.allCases.map { slot in
                AXDataSeriesDescriptor(
                    name: names[slot], isContinuous: true,
                    dataPoints: curves[slot].points.map {
                        AXDataPoint(x: Double($0.step), y: $0.value)
                    })
            })
    }
}
