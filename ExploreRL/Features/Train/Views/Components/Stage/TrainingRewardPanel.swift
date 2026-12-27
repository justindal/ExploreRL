import SwiftUI

struct TrainingRewardPanel: View {
    let state: TrainingState
    let algorithm: AlgorithmType
    let goal: Double?
    var caption: String?
    var chartHeight: CGFloat = 160
    var checkpoints: [RunCheckpoint] = []
    @State private var selectedStep: Int?

    var body: some View {
        let curve = RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory)
        let visibleGoal = goal.flatMap { curve.isWithinReach($0) ? $0 : nil }
        let selection = selectedStep.flatMap(curve.average(near:))
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selection.map { "Average at \($0.step.formatted()) steps" } ?? "Average reward")
                        .font(.app(.subheadline).weight(.medium))
                        .foregroundStyle(AppColor.secondaryInk)
                    Text(formatted(selection?.value ?? state.meanReward))
                        .font(.system(size: 60, weight: .bold))
                        .foregroundStyle(AppColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                    Group {
                        if let caption {
                            Text(caption)
                                .font(.app(.subheadline).weight(.semibold))
                                .foregroundStyle(AppColor.secondaryInk)
                        } else {
                            changeLabel(curve.change)
                        }
                    }
                    .opacity(selection == nil ? 1 : 0)
                }
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 8) {
                    AlgorithmChip(text: algorithm.rawValue)
                    if caption == nil, state.isSolved(goal: goal) {
                        Label("Solved", systemImage: "checkmark.seal.fill")
                            .labelStyle(CompactLabelStyle())
                            .font(.app(.subheadline).weight(.semibold))
                            .foregroundStyle(AppColor.improving)
                    } else if let goal, visibleGoal == nil {
                        Text("Goal \(goal.formatted())")
                            .font(.app(.caption).weight(.medium))
                            .foregroundStyle(AppColor.secondaryInk)
                    }
                }
            }
            .monospacedDigit()
            .padding(.horizontal, 24)

            RewardCurveChart(
                curve: curve, goal: visibleGoal, isGrowing: state.status == .training,
                checkpoints: checkpoints.map(\.step), selectedStep: $selectedStep
            )
                .frame(height: chartHeight)
        }
    }

    @ViewBuilder
    private func changeLabel(_ change: RewardCurve.Change?) -> some View {
        if let change {
            let isImproving = change.amount >= 0
            Label(
                "\(formatted(abs(change.amount))) in the last \(change.steps.formatted()) steps",
                systemImage: isImproving ? "arrow.up" : "arrow.down"
            )
            .labelStyle(CompactLabelStyle())
            .font(.app(.subheadline).weight(.semibold))
            .foregroundStyle(isImproving ? AppColor.improving : AppColor.declining)
            .accessibilityLabel(
                "\(isImproving ? "Up" : "Down") \(formatted(abs(change.amount))) in the last \(change.steps) steps"
            )
        }
    }

    private func formatted(_ value: Double?) -> String {
        guard let value else { return "—" }
        let digits = abs(value) < 10 ? 2 : 1
        return value.formatted(.number.precision(.fractionLength(digits)))
    }
}

private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon
            configuration.title
        }
    }
}
