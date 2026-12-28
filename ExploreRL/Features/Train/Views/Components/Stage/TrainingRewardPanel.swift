import SwiftUI

struct TrainingRewardPanel: View {
    let state: TrainingState
    let algorithm: AlgorithmType
    let goal: Double?
    var caption: String?
    var chartHeight: CGFloat = 160
    var checkpoints: [RunCheckpoint] = []
    var isCompact = false
    @State private var selectedStep: Int?

    var body: some View {
        let curve = RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory)
        let visibleGoal = goal.flatMap { curve.isWithinReach($0) ? $0 : nil }
        let selection = selectedStep.flatMap(curve.average(near:))
        layout {
            header(curve, selection: selection, hasVisibleGoal: visibleGoal != nil)
                .monospacedDigit()

            RewardCurveChart(
                curve: curve, goal: visibleGoal, isGrowing: state.status == .training,
                checkpoints: checkpoints.map(\.step), selectedStep: $selectedStep
            )
                .frame(height: chartHeight)
        }
    }

    private var layout: AnyLayout {
        isCompact
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
    }

    @ViewBuilder
    private func header(
        _ curve: RewardCurve, selection: RewardCurve.Point?, hasVisibleGoal: Bool
    ) -> some View {
        if isCompact {
            VStack(alignment: .leading, spacing: 8) {
                average(curve, selection: selection)
                standing(hasVisibleGoal: hasVisibleGoal)
            }
            .frame(width: 180, alignment: .leading)
            .padding(.leading, 24)
        } else {
            HStack(alignment: .top) {
                average(curve, selection: selection)
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 8) {
                    AlgorithmChip(text: algorithm.rawValue)
                    standing(hasVisibleGoal: hasVisibleGoal)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private func average(_ curve: RewardCurve, selection: RewardCurve.Point?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(selection.map { "Average at \($0.step.formatted()) steps" } ?? "Average reward")
                .font(.app(.subheadline).weight(.medium))
                .foregroundStyle(AppColor.secondaryInk)
            Text(formatted(selection?.value ?? state.meanReward))
                .font(.system(size: isCompact ? 44 : 60, weight: .bold))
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
    }

    @ViewBuilder
    private func standing(hasVisibleGoal: Bool) -> some View {
        if caption == nil, state.isSolved(goal: goal) {
            Label("Solved", systemImage: "checkmark.seal.fill")
                .labelStyle(CompactLabelStyle())
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(AppColor.improving)
        } else if let goal, !hasVisibleGoal {
            Text("Goal \(goal.formatted())")
                .font(.app(.caption).weight(.medium))
                .foregroundStyle(AppColor.secondaryInk)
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
