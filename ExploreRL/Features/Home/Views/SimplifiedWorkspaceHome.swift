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
                        section("Training now") {
                            HomeRunRow(id: runID, title: story.title(for: runID), vm: story.vm) {
                                actions.openEnvironment(runID)
                            }
                        }
                    }
                    agents
                }
                VStack(alignment: .leading, spacing: 32) {
                    if let suggestion = story.suggestion {
                        section("Try next") {
                            HomeSuggestionRow(spec: suggestion) {
                                actions.openEnvironment(suggestion.id)
                            }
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
            }
        }
    }

    private var lessons: some View {
        VStack(alignment: .leading, spacing: 6) {
            HomeSectionHeader(title: "Learn") {
                Button("See all", action: openExplore)
            }
            ForEach([ExploreItem.rlLoop, .returns, .exploration]) { item in
                NavigationLink(value: item) { HomeLearnRow(item: item) }
                    .buttonStyle(.plain)
                if item != .exploration { Divider() }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HomeSectionHeader(title: title)
            content()
        }
    }
}
