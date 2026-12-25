import SwiftUI

struct SessionShowcaseCard: View {
    let session: SavedSession
    let isFeatured: Bool
    var showsPlayBadge = false

    var body: some View {
        poster
            .overlay(alignment: .bottomTrailing) {
                if showsPlayBadge {
                    badge
                        .foregroundStyle(Color(hex: 0x10182F))
                        .background(.white, in: .capsule)
                        .padding(isFeatured ? 18 : 12)
                        .accessibilityHidden(true)
                }
            }
    }

    @ViewBuilder
    private var poster: some View {
        if isFeatured {
            SessionPosterCard(session: session, minHeight: 274)
        } else {
            EnvironmentPosterTile(
                environmentID: session.environmentID, title: session.name, detail: detail)
        }
    }

    @ViewBuilder
    private var badge: some View {
        if isFeatured {
            Text("Evaluate")
                .font(.app(.headline))
                .padding(.horizontal, 22)
                .frame(minHeight: 44)
        } else {
            Image(systemName: "play.fill")
                .font(.app(.subheadline))
                .frame(width: 40, height: 40)
        }
    }

    private var detail: String {
        session.trainingState.meanReward.map { "\($0.rewardText) average" }
            ?? session.algorithmType.rawValue
    }
}
