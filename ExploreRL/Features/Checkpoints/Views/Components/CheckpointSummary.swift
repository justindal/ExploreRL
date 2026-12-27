import SwiftUI

struct CheckpointSummary: View {
    let checkpoint: RunCheckpoint
    let isBest: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text("At \(checkpoint.step.formatted()) steps")
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                if isBest { BestBadge() }
            }
            Text(checkpoint.details.averageReward?.rewardText ?? "—")
                .font(.system(size: 52, weight: .bold))
                .foregroundStyle(AppColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text("Average reward after \(formatTime(checkpoint.details.trainingSeconds)) of training")
                .font(.app(.subheadline))
                .foregroundStyle(AppColor.secondaryInk)
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .animation(.snappy(duration: 0.2), value: checkpoint.step)
    }
}
