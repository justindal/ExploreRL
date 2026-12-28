import SwiftUI

struct SavedSessionRow: View {
    let session: SavedSession
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: session.environmentID))
                .frame(width: 60, height: 60)
                .outlinedClip(in: .rect(cornerRadius: 15, style: .continuous))
                .notUploadedBadge(session.id, isCompact: true)

            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Text(session.name)
                        .font(.app(.headline))
                        .foregroundStyle(AppColor.ink)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    if !session.name.localizedStandardContains(environmentTitle) {
                        Text(environmentTitle)
                            .font(.app(.subheadline))
                            .foregroundStyle(AppColor.secondaryInk)
                    }
                    Text(
                        "\(session.algorithmType.rawValue), \(session.results.currentTimestep.formatted()) steps"
                    )
                        .font(.app(.caption))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let reward = session.results.meanReward {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(reward.rewardText)
                            .font(.app(.headline))
                            .foregroundStyle(AppColor.ink)
                        Text("average")
                            .font(.app(.caption))
                            .foregroundStyle(AppColor.secondaryInk)
                    }
                }
            }
            .monospacedDigit()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var environmentTitle: String {
        environmentTitles[session.environmentID] ?? session.environmentID
    }
}
