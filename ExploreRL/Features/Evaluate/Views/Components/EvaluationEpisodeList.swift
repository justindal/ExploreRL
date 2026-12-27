import SwiftUI

struct EvaluationEpisodeList: View {
    let episodes: [EvaluationEpisode]
    let best: EvaluationEpisode?
    @State private var showsAll = false

    private static let shortCount = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsHeading(title: "Episodes")
                .padding(.horizontal, 8)
            SettingsRowGroup {
                ForEach(visible) { episode in
                    EvaluationEpisodeRow(episode: episode, isBest: episode == best)
                }
                if visible.count < episodes.count {
                    Button("Show all \(episodes.count)") { showsAll = true }
                        .buttonStyle(.plain)
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(AppColor.brand)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .contentShape(.rect)
                }
            }
            .runSettingsCard()
        }
    }

    private var visible: [EvaluationEpisode] {
        showsAll ? episodes : Array(episodes.prefix(Self.shortCount))
    }
}

private struct EvaluationEpisodeRow: View {
    let episode: EvaluationEpisode
    let isBest: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("Episode \(episode.number)")
                        .font(.app(.body).weight(.medium))
                        .foregroundStyle(AppColor.ink)
                    if isBest { BestBadge() }
                }
                Text(episode.length == 1 ? "1 step" : "\(episode.length.formatted()) steps")
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            Spacer(minLength: 12)
            Text(episode.reward.rewardText)
                .font(.app(.body).weight(.semibold))
                .foregroundStyle(AppColor.ink)
                .accessibilityLabel("Reward \(episode.reward.rewardText)")
        }
        .monospacedDigit()
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .accessibilityElement(children: .combine)
    }
}
