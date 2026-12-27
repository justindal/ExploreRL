import SwiftUI

struct ModernSessionDetail: View {
    let session: SavedSession
    let state: TrainingState
    let issue: SessionCompatibilityIssue?
    let chartsError: String?
    let lacksReplayData: Bool
    let canBeWatched: Bool
    let checkpoints: CheckpointSource?
    @Environment(\.environmentTitles) private var environmentTitles
    @Environment(\.environmentGoals) private var environmentGoals

    var body: some View {
        StagePage(
            poster: poster,
            progress: state.progress(totalTimesteps: session.trainingConfig.totalTimesteps)
        ) {
            header
        } sheet: {
            details
        } title: { scroll in
            StageNavigationTitle(
                poster: poster, title: session.name, activity: savedDescription,
                reward: state.meanReward, scroll: scroll)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(session.name)
                    .font(.app(.largeTitle).bold())
                Text(savedDescription)
                    .font(.app(.subheadline).weight(.medium))
                    .opacity(0.85)
            }
            .foregroundStyle(poster.ink)
            .padding(.horizontal, 24)
            .accessibilityElement(children: .combine)
            .stageTitle()

            EnvironmentPosterArt(poster: poster)
                .frame(height: 290)
                .padding(.bottom, -36)
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let issue {
                SessionNotice(message: issue.message)
                    .padding(.horizontal, 24)
            }
            if state.hasHistory {
                let goal = environmentGoals[session.environmentID]
                TrainingRewardPanel(
                    state: state, algorithm: session.algorithmType, goal: goal,
                    caption: session.goalDescription(goal),
                    checkpoints: checkpoints?.checkpoints ?? [])
            }
            if let chartsError {
                SessionNotice(message: chartsError)
                    .padding(.horizontal, 24)
            }
            if lacksReplayData, issue == nil {
                SessionRefillNote()
                    .padding(.horizontal, 24)
            }
            if canBeWatched {
                WatchAgentRow(session: session)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if let checkpoints {
                CheckpointsPanel(source: checkpoints)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if session.playGame != nil {
                RaceAgentRow(session: session)
                    .padding(.horizontal, AppLayout.spacing)
            }
            SessionFacts(session: session, state: state, showsLosses: false)
                .padding(.horizontal, 24)
            settings
                .padding(.horizontal, 24)
            if state.hasHistory {
                TrainingChartsSection(state: state)
                    .padding(.horizontal, 24)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Run settings")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Spacer()
                NavigationLink("See all") { SessionSettingsView(session: session, state: state).runBarInset() }
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.brand)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
            }
            SessionFactList(facts: session.keySettings)
        }
    }

    private var savedDescription: String {
        let saved = session.savedDescription()
        let title = environmentTitles[session.environmentID] ?? session.environmentID
        return session.name.localizedStandardContains(title)
            ? saved.prefix(1).uppercased() + saved.dropFirst() : "\(title), \(saved)"
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: session.environmentID) }
}
