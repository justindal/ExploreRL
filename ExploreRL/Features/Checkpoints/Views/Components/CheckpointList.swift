import SwiftUI

struct CheckpointList: View {
    let checkpoints: [RunCheckpoint]
    let selected: RunCheckpoint?
    let best: RunCheckpoint?
    let onSelect: (RunCheckpoint) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(checkpoints.reversed()) { checkpoint in
                Button { onSelect(checkpoint) } label: {
                    CheckpointRow(
                        checkpoint: checkpoint, isSelected: checkpoint.step == selected?.step,
                        isBest: checkpoint.step == best?.step)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(checkpoint.step == selected?.step ? .isSelected : [])
                if checkpoint.step != checkpoints.first?.step { Divider() }
            }
        }
        .surfacePanel(padding: 6, horizontalPadding: 18)
    }
}

private struct CheckpointRow: View {
    let checkpoint: RunCheckpoint
    let isSelected: Bool
    let isBest: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                .font(.app(.title3))
                .foregroundStyle(isSelected ? AppColor.brand : AppColor.ink.opacity(0.25))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("\(checkpoint.step.formatted()) steps")
                        .font(.app(.body).weight(.medium))
                        .foregroundStyle(AppColor.ink)
                    if isBest { BestCheckpointBadge() }
                }
                Text("Episode \(checkpoint.details.episodeCount.formatted())")
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            Spacer(minLength: 12)
            Text(checkpoint.details.averageReward?.rewardText ?? "—")
                .font(.app(.body).weight(.semibold))
                .foregroundStyle(AppColor.ink)
                .accessibilityLabel(
                    "Average reward \(checkpoint.details.averageReward?.rewardText ?? "unknown")")
        }
        .monospacedDigit()
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
