import SwiftUI

struct SessionPosterCard: View {
    let session: SavedSession
    var minHeight: CGFloat = 190
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        EnvironmentPosterArt(poster: poster)
            .frame(minHeight: minHeight)
            .overlay(alignment: .top) { header }
            .notUploadedBadge(session.id)
            .outlinedClip(in: .rect(cornerRadius: 26, style: .continuous))
            .contentShape(.rect(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            VStack(alignment: .leading, spacing: 3) {
                Text(session.name)
                    .font(.app(.title3).bold())
                    .lineLimit(2)
                Text(detail)
                    .font(.app(.footnote).weight(.medium))
                    .opacity(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let reward = session.results.meanReward {
                VStack(alignment: .trailing, spacing: 3) {
                    Text(reward.rewardText)
                        .font(.app(.title3).bold())
                    Text("average")
                        .font(.app(.footnote).weight(.medium))
                        .opacity(0.85)
                }
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.leading)
        .foregroundStyle(poster.ink)
        .padding(18)
    }

    private var detail: String {
        let steps = "\(session.results.currentTimestep.formatted()) steps"
        let title = environmentTitles[session.environmentID] ?? session.environmentID
        let parts = [session.algorithmType.rawValue, steps]
        return (session.name.localizedStandardContains(title) ? parts : [title] + parts)
            .joined(separator: ", ")
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: session.environmentID)
    }
}
