import SwiftUI

struct HomeAgentCard: View {
    let session: SavedSession
    let onWatch: () -> Void
    @Environment(\.environmentTitles) private var environmentTitles
    @ScaledMetric(relativeTo: .headline) private var width = 150.0

    var body: some View {
        Button(action: onWatch) {
            EnvironmentPosterArt(poster: poster)
                .frame(width: min(width, 260))
                .frame(minHeight: 188)
                .overlay(alignment: .topLeading) { label }
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: 0x10182F))
                        .frame(width: 34, height: 34)
                        .background(.white, in: .circle)
                        .padding(12)
                }
                .outlinedClip(in: .rect(cornerRadius: 26, style: .continuous))
                .contentShape(.rect(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the evaluation for this agent")
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(environmentTitles[session.environmentID] ?? session.environmentID)
                .font(.app(.headline))
                .lineLimit(2)
            Text(detail)
                .font(.app(.footnote).weight(.medium))
                .opacity(0.8)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(poster.ink)
        .padding(16)
    }

    private var detail: String {
        session.results.meanReward.map { "\($0.scoreText) average" }
            ?? session.algorithmType.rawValue
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: session.environmentID)
    }
}

private struct HomeAgentMenu: ViewModifier {
    let session: SavedSession
    let actions: HomeActions
    @Environment(\.openPlay) private var openPlay
    @Environment(\.openWatch) private var openWatch

    func body(content: Content) -> some View {
        content.contextMenu {
            Group {
                Button("Keep Training", systemImage: "play.fill") {
                    actions.continueTraining(session, .agent(session.id))
                }
                Button("Evaluate", systemImage: "checkmark.circle") { actions.evaluate(session) }
            }
            .disabled(SessionCompatibility.issue(with: session) != nil)
            WatchAgentMenuButton(session: session, openWatch: openWatch)
            RaceAgentMenuButton(session: session, openPlay: openPlay)
        }
    }
}

extension View {
    func homeAgentMenu(session: SavedSession, actions: HomeActions) -> some View {
        modifier(HomeAgentMenu(session: session, actions: actions))
    }
}
