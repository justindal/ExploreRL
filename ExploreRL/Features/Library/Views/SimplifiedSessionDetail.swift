import SwiftUI

struct SimplifiedSessionDetail: View {
    let session: SavedSession
    let state: TrainingState
    let issue: SessionCompatibilityIssue?
    let chartsError: String?
    let lacksReplayData: Bool
    let canBeWatched: Bool
    let checkpoints: CheckpointSource?
    @Environment(\.environmentGoals) private var environmentGoals

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                    .padding(.horizontal, 20)
                if let issue {
                    SessionNotice(message: issue.message)
                        .padding(.horizontal, 20)
                }
                if state.hasHistory {
                    SessionRewardSummary(
                        session: session, state: state,
                        goal: environmentGoals[session.environmentID],
                        checkpoints: checkpoints?.checkpoints ?? [])
                }
                if let chartsError {
                    SessionNotice(message: chartsError)
                        .padding(.horizontal, 20)
                }
                if lacksReplayData, issue == nil {
                    SessionRefillNote()
                        .padding(.horizontal, 20)
                }
                if canBeWatched {
                    WatchAgentRow(session: session)
                        .padding(.horizontal, 20)
                }
                if let checkpoints {
                    CheckpointsPanel(source: checkpoints)
                        .padding(.horizontal, 20)
                }
                if session.playGame != nil {
                    RaceAgentRow(session: session)
                        .padding(.horizontal, 20)
                }
                VStack(spacing: 0) {
                    SessionFactList(facts: session.progressFacts + session.keySettings)
                    Divider()
                    allDetailsLink
                }
                .padding(.horizontal, 20)
            }
            .padding(.vertical, 8)
        }
        .background(AppColor.paper)
        .toolbar {
            #if os(iOS)
                ToolbarItem(placement: .principal) { Text(verbatim: "").accessibilityHidden(true) }
            #endif
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: session.environmentID))
                .frame(width: 76, height: 76)
                .outlinedClip(in: .rect(cornerRadius: 19, style: .continuous))
            SessionTitle(session: session)
        }
    }

    private var allDetailsLink: some View {
        NavigationLink {
            SessionSettingsView(session: session, state: state, showsCharts: true)
                .runBarInset()
        } label: {
            HStack {
                Text("All charts and settings")
                Spacer()
                Image(systemName: "chevron.right")
                    .imageScale(.small)
            }
            .font(.app(.subheadline).weight(.semibold))
            .foregroundStyle(AppColor.brand)
            .frame(minHeight: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
