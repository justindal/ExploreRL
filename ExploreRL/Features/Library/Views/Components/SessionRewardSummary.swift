import SwiftUI

struct SessionRewardSummary: View {
    let session: SavedSession
    let state: TrainingState
    let goal: Double?
    var checkpoints: [RunCheckpoint] = []
    @State private var selectedStep: Int?

    var body: some View {
        let curve = RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory)
        let selection = selectedStep.flatMap(curve.average(near:))
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(selection.map { "Average at \($0.step.formatted()) steps" } ?? "Average reward")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        reward(selection?.value ?? state.meanReward)
                        Spacer(minLength: 12)
                        caption
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        reward(selection?.value ?? state.meanReward)
                        caption
                    }
                }
            }
            .monospacedDigit()
            .padding(.horizontal, 20)

            RewardCurveChart(
                curve: curve, goal: goal.flatMap { curve.isWithinReach($0) ? $0 : nil },
                checkpoints: checkpoints.map(\.step), selectedStep: $selectedStep
            )
            .frame(height: 160)
        }
    }

    private func reward(_ value: Double?) -> some View {
        Text(value?.rewardText ?? "—")
            .font(.system(size: 44, weight: .bold))
            .foregroundStyle(AppColor.ink)
            .lineLimit(1)
            .contentTransition(.numericText())
    }

    @ViewBuilder
    private var caption: some View {
        if let text = session.goalDescription(goal) {
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppColor.secondaryInk)
        }
    }
}
