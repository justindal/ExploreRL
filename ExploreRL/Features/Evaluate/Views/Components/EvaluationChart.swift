import Charts
import SwiftUI

/// The reward of every episode, drawn as its distance from the average.
struct EvaluationChart: View {
    let episodes: [EvaluationEpisode]
    let average: Double?
    let goal: Double?
    let slots: Int
    @Binding var selectedNumber: Int?

    var body: some View {
        let curve = RewardCurve(steps: episodes.map(\.number), rewards: episodes.map(\.reward))
        let goal = goal.flatMap { curve.isWithinReach($0) ? $0 : nil }
        let numbers = 0.4...(Double(max(1, slots)) + 0.6)
        let values = curve.valueRange(including: goal)
        AnimatedChartScale(x: numbers, y: values, containing: curve.episodes, goal: goal) { x, y in
            Chart {
                ForEach(waiting, id: \.self) { number in
                    PointMark(
                        x: .value("Episode", number),
                        y: .value("Average", average ?? (y.lowerBound + y.upperBound) / 2))
                    .symbolSize(dotSize / 5)
                    .foregroundStyle(AppColor.ink.opacity(0.18))
                }
                .accessibilityHidden(true)

                if let average {
                    RuleMark(
                        xStart: .value("Start", x.lowerBound),
                        xEnd: .value("End", Double(episodes.count) + 0.6),
                        y: .value("Average", average)
                    )
                    .foregroundStyle(AppColor.brand.opacity(0.55))
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                    .accessibilityHidden(true)

                    ForEach(episodes) { episode in
                        RuleMark(
                            x: .value("Episode", episode.number),
                            yStart: .value("Average", average),
                            yEnd: .value("Reward", episode.reward)
                        )
                        .foregroundStyle(AppColor.brand.opacity(isDimmed(episode) ? 0.08 : 0.22))
                        .lineStyle(StrokeStyle(lineWidth: stemWidth, lineCap: .round))
                    }
                    .accessibilityHidden(true)
                }

                if let goal {
                    RuleMark(y: .value("Goal", goal))
                        .foregroundStyle(AppColor.ink.opacity(0.35))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 4]))
                        .accessibilityHidden(true)
                }

                ForEach(episodes) { episode in
                    PointMark(
                        x: .value("Episode", episode.number), y: .value("Reward", episode.reward)
                    )
                    .symbolSize(dotSize)
                    .foregroundStyle(AppColor.brand.opacity(isDimmed(episode) ? 0.3 : 1))
                    .accessibilityLabel("Episode \(episode.number)")
                    .accessibilityValue(
                        "Reward \(episode.reward.rewardText), \(episode.length) steps")
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXScale(domain: x)
            .chartYScale(domain: y)
            .chartXSelection(value: $selectedNumber)
        }
        .animation(.smooth, value: values)
        .animation(.smooth, value: numbers)
        .id(episodes.isEmpty)
        .transition(.opacity)
    }

    private var waiting: [Int] {
        episodes.count < slots ? Array(episodes.count + 1...slots) : []
    }

    private func isDimmed(_ episode: EvaluationEpisode) -> Bool {
        guard let selectedNumber, episodes.contains(where: { $0.number == selectedNumber })
        else { return false }
        return episode.number != selectedNumber
    }

    private var dotSize: Double {
        switch slots {
        case ...12: 130
        case ...30: 70
        case ...60: 34
        default: 18
        }
    }

    private var stemWidth: Double {
        switch slots {
        case ...12: 8
        case ...30: 5
        case ...60: 3
        default: 2
        }
    }
}
