import SwiftUI

struct SimplifiedEnvironmentRow: View {
    let environmentID: String
    let title: String
    let summary: String
    let reward: Double?
    let isSolved: Bool
    let state: TrainingState
    let totalTimesteps: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: environmentID))
                .frame(width: 76, height: 76)
                .outlinedClip(in: .rect(cornerRadius: 18, style: .continuous))

            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(title)
                            .foregroundStyle(AppColor.ink)
                        if isSolved { SolvedMark().foregroundStyle(AppColor.improving) }
                    }
                    .font(.app(.headline))
                    Text(summary)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppColor.secondaryInk)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    if isActive {
                        ProgressView(value: min(1, state.progress(totalTimesteps: totalTimesteps)))
                            .tint(AppColor.brand)
                            .accessibilityLabel("Training progress")
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

                rewardLabel
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var rewardLabel: some View {
        if let value = isActive ? state.meanReward : reward {
            VStack(alignment: .trailing, spacing: 2) {
                Text(value.formatted(.number.precision(.fractionLength(0...1))))
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(isActive ? "average" : "best")
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .monospacedDigit()
        }
    }

    private var isActive: Bool {
        state.status == .training || state.status == .paused
    }
}
