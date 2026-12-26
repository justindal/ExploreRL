import SwiftUI

struct WatchLaneLabel: View {
    let lane: WatchLane
    let isRow: Bool
    @Environment(\.playPalette) private var palette

    var body: some View {
        Group {
            if isRow {
                HStack(alignment: .center, spacing: 12) {
                    names
                    Spacer(minLength: 0)
                    score(size: 28)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    names
                    VStack(alignment: .leading, spacing: 0) {
                        score(size: 30)
                        Text("Score")
                            .font(.app(.caption).weight(.medium))
                            .foregroundStyle(palette.secondaryInk)
                    }
                }
            }
        }
        .foregroundStyle(palette.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(lane.version.title)
                .font(.app(.headline))
            Text(lane.version.stepText)
                .font(.app(.footnote).weight(.medium))
                .foregroundStyle(palette.secondaryInk)
                .monospacedDigit()
        }
    }

    private func score(size: Double) -> some View {
        Text(lane.failure == nil ? lane.frame?.score.rewardText ?? "0" : "–")
            .font(.system(size: size, weight: .bold))
            .monospacedDigit()
    }
}
