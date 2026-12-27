import SwiftUI

struct EvaluationRewardPanel: View {
    let state: EvaluationState
    let algorithm: AlgorithmType
    let trainingReward: Double?
    let goal: Double?
    var chartHeight: CGFloat = 120
    @State private var selectedNumber: Int?
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        let episodes = state.episodes
        let selection = episodes.first { $0.number == selectedNumber }
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selection.map { "Episode \($0.number)" } ?? state.averageTitle)
                        .font(.app(.subheadline).weight(.medium))
                        .foregroundStyle(AppColor.secondaryInk)
                    Text((selection?.reward ?? state.meanReward)?.rewardText ?? "—")
                        .font(.system(size: usesPosters ? 60 : 44, weight: .bold))
                        .foregroundStyle(AppColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                    caption(for: selection)
                        .font(.app(.subheadline).weight(.semibold))
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 8) {
                    AlgorithmChip(text: algorithm.rawValue)
                    if isSolved {
                        Label("Solved", systemImage: "checkmark.seal.fill")
                            .labelStyle(CompactLabelStyle())
                            .font(.app(.subheadline).weight(.semibold))
                            .foregroundStyle(AppColor.improving)
                    }
                    if let goal { EvaluationGoalKey(goal: goal) }
                }
            }
            .monospacedDigit()
            .padding(.horizontal, 24)
            EvaluationChart(
                episodes: episodes, average: state.meanReward, goal: goal,
                slots: state.status == .running ? state.totalEpisodes : episodes.count,
                selectedNumber: $selectedNumber
            )
            .frame(height: chartHeight)
        }
        .animation(.smooth(duration: 0.3), value: state.meanReward)
    }

    @ViewBuilder
    private func caption(for selection: EvaluationEpisode?) -> some View {
        if let selection {
            Text("\(selection.length.formatted()) steps")
                .foregroundStyle(AppColor.secondaryInk)
        } else if let average = state.meanReward, let trainingReward {
            let difference = average - trainingReward
            let digits = abs(average) < 10 ? 2 : 1
            let amount = abs(difference).formatted(.number.precision(.fractionLength(0...digits)))
            if amount == 0.0.rewardText {
                Text("Same as in training")
                    .foregroundStyle(AppColor.secondaryInk)
            } else {
                Label(
                    "\(amount) \(difference > 0 ? "above" : "below") training",
                    systemImage: difference > 0 ? "arrow.up" : "arrow.down"
                )
                .labelStyle(CompactLabelStyle())
                .foregroundStyle(difference > 0 ? AppColor.improving : AppColor.declining)
            }
        } else {
            Text(state.meanReward == nil ? "Playing the first episode" : " ")
                .foregroundStyle(AppColor.secondaryInk)
        }
    }

    private var isSolved: Bool {
        SolvedRule.isMet(
            averageReward: state.meanReward, episodeCount: state.episodeRewards.count, goal: goal)
    }
}

private struct EvaluationGoalKey: View {
    let goal: Double

    var body: some View {
        HStack(spacing: 6) {
            Line()
                .stroke(AppColor.ink.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                .frame(width: 21, height: 2)
                .accessibilityHidden(true)
            Text("Goal \(goal.formatted())")
                .font(.app(.caption).weight(.medium))
                .foregroundStyle(AppColor.secondaryInk)
        }
        .fixedSize()
    }

    private nonisolated struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            }
        }
    }
}
