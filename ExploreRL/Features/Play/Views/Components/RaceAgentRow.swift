import SwiftUI

struct RaceAgentRow: View {
    let session: SavedSession
    @Environment(\.openPlay) private var openPlay

    var body: some View {
        if let game = session.playGame {
            HStack(spacing: 14) {
                Image(systemName: "flag.checkered")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(AppColor.brand)
                    .frame(width: 44, height: 44)
                    .background(AppColor.brand.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Race this agent")
                        .font(.app(.headline))
                        .foregroundStyle(AppColor.ink)
                    Text("Play \(game.title) from the same start")
                        .font(.app(.subheadline))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                PlayCapsuleButton(title: "Race") { openPlay(game, against: session) }
                    .disabled(SessionCompatibility.issue(with: session) != nil)
                    .accessibilityLabel("Race this agent")
            }
            .surfacePanel(padding: 14)
        }
    }
}

struct RaceAgentMenuButton: View {
    let session: SavedSession
    let openPlay: OpenPlayAction

    var body: some View {
        if let game = session.playGame {
            Button("Race This Agent", systemImage: "flag.checkered") {
                openPlay(game, against: session)
            }
            .disabled(SessionCompatibility.issue(with: session) != nil)
        }
    }
}
