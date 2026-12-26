import Gymnazo
import SwiftUI

struct SimplifiedHomeView: View {
    let envSpecs: [EnvSpec]
    let showsLearn: Bool
    let runID: String?
    @Bindable var vm: TrainViewModel
    let home: HomeViewModel
    let actions: HomeActions

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                if let runID {
                    section(vm.isFinished(runID) ? "Finished training" : "Training now") {
                        HomeRunRow(id: runID, title: title(for: runID), vm: vm) {
                            actions.openEnvironment(runID, .hero)
                        }
                        .homeRunSource(.hero, cornerRadius: 18)
                    }
                }
                if let run = home.unfinishedRun(besides: runID) {
                    section("Pick up where you left off") {
                        HomeContinueRow(run: run) { actions.continueTraining(run, .recentRun) }
                            .homeRunSource(.recentRun, cornerRadius: 15)
                    }
                } else if let close = home.closeAgent(besides: runID) {
                    section("Almost there") {
                        HomeCloseRow(agent: close) {
                            actions.continueTraining(close.session, .closeAgent)
                        }
                        .homeRunSource(.closeAgent, cornerRadius: 15)
                    }
                }
                agents
                HomePlaySection(play: home.play, margin: 0)
                if let collection = home.collection {
                    section("Environments", detail: collection.summary) {
                        HomeCollectionGrid(collection: collection) {
                            actions.openEnvironment($0, .environment($0))
                        }
                    }
                }
                if let suggestion {
                    section("Try next") {
                        HomeSuggestionRow(spec: suggestion) {
                            actions.openEnvironment(suggestion.id, .suggestion)
                        }
                        .homeRunSource(.suggestion, cornerRadius: 15)
                    }
                }
                if showsLearn {
                    lessons
                }
            }
            .padding(.vertical, 12)
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
        .navigationTitle("Home")
        .toolbar {
            ToolbarItem(placement: .primaryAction) { HomeSettingsLink(color: AppColor.ink) }
        }
    }

    private var agents: some View {
        VStack(alignment: .leading, spacing: 6) {
            HomeSectionHeader(title: "Your agents") {
                if !home.sessions.isEmpty {
                    Button("See all", action: actions.openLibrary)
                }
            }
            if home.sessions.isEmpty {
                Text("Agents you save show up here.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            ForEach(home.recentSessions.prefix(3)) { session in
                Button { actions.evaluate(session) } label: { SavedSessionRow(session: session) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens the evaluation for this agent")
                    .homeAgentMenu(session: session, actions: actions)
                    .homeRunSource(.agent(session.id), cornerRadius: 15)
            }
        }
    }

    private var lessons: some View {
        VStack(alignment: .leading, spacing: 6) {
            HomeSectionHeader(title: "Learn") {
                NavigationLink("See all", value: HomeRoute.explore)
            }
            HomeLearnList(lessons: Array(home.lessons.prefix(3)))
        }
    }

    private func section(
        _ title: String, detail: String = "", @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title) {
                Text(detail).foregroundStyle(AppColor.secondaryInk)
            }
            content()
        }
    }

    private var suggestion: EnvSpec? {
        home.suggestion(in: envSpecs, currentRunID: runID)
    }

    private func title(for id: String) -> String {
        envSpecs.first { $0.id == id }?.title ?? vm.runName(for: id)
    }
}
