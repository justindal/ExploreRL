import SwiftUI

struct SessionShowcaseCard: View {
    let session: SavedSession
    let isFeatured: Bool

    var body: some View {
        if isFeatured {
            SessionPosterCard(session: session, minHeight: 274)
        } else {
            EnvironmentPosterTile(
                environmentID: session.environmentID, title: session.name, detail: detail)
        }
    }

    private var detail: String {
        session.trainingState.meanReward.map { "\($0.rewardText) average" }
            ?? session.algorithmType.rawValue
    }
}
