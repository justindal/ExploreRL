import Gymnazo
import SwiftUI

struct SimplifiedWorkspaceHome: View {
    let story: HomeStory
    let showsLearn: Bool
    let actions: HomeActions
    let openExplore: () -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 340), spacing: 40, alignment: .top)],
                alignment: .leading, spacing: 32
            ) {
                VStack(alignment: .leading, spacing: 32) {
                    if let runID = story.runID {
                        section(story.vm.isFinished(runID) ? "Finished training" : "Training now") {
                            HomeRunRow(id: runID, title: story.title(for: runID), vm: story.vm) {
                                actions.openEnvironment(runID, .hero)
                            }
                            .homeRunSource(.hero, cornerRadius: 18)
                        }
                    }
                    if let run = story.unfinishedRun {
                        section("Pick up where you left off") {
                            HomeContinueRow(run: run) {
                                actions.continueTraining(run, .recentRun)
                            }
                            .homeRunSource(.recentRun, cornerRadius: 15)
                        }
                    } else if let close = story.home.closeAgent(besides: story.runID) {
                        section("Almost there") {
                            HomeCloseRow(agent: close) {
                                actions.continueTraining(close.session, .closeAgent)
                            }
                            .homeRunSource(.closeAgent, cornerRadius: 15)
                        }
                    }
                    agents
                    HomePlaySection(play: story.home.play, margin: 0)
                }
                VStack(alignment: .leading, spacing: 32) {
                    if let collection = story.home.collection {
                        section("Environments", detail: collection.summary) {
                            HomeCollectionGrid(collection: collection) {
                                actions.openEnvironment($0, .environment($0))
                            }
                        }
                    }
                    if let suggestion = story.suggestion {
                        section("Try next") {
                            HomeSuggestionRow(spec: suggestion) {
                                actions.openEnvironment(suggestion.id, .suggestion)
                            }
                            .homeRunSource(.suggestion, cornerRadius: 15)
                        }
                    }
                    if showsLearn { lessons }
                }
            }
            .frame(maxWidth: AppLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .navigationTitle("Home")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var agents: some View {
        VStack(alignment: .leading, spacing: 6) {
            HomeSectionHeader(title: "Your agents") {
                if !story.home.sessions.isEmpty {
                    Button("See all", action: actions.openLibrary)
                }
            }
            if story.home.sessions.isEmpty {
                Text("Agents you save show up here.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .padding(.horizontal, 4)
            }
            ForEach(story.home.recentSessions) { session in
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
                Button("See all", action: openExplore)
            }
            HomeLearnList(lessons: story.home.lessons)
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
}
