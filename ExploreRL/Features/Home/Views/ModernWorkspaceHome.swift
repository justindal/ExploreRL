import Gymnazo
import SwiftUI

struct ModernWorkspaceHome: View {
    let story: HomeStory
    let showsLearn: Bool
    let actions: HomeActions
    let openExplore: () -> Void

    var body: some View {
        StagePage(poster: story.poster, pinsHeader: true) {
            HomeHero(
                headline: story.headline, poster: story.poster,
                live: LiveRunStage(id: story.runID, vm: story.vm),
                isRendering: story.runID.map {
                    story.vm.trainingConfig(for: $0).renderDuringTraining
                } ?? true,
                openRun: story.runID.map { id in { actions.openEnvironment(id, .hero) } }
            ) {
                WorkspaceHeroBar(story: story, actions: actions)
                    .frame(maxWidth: 440)
            }
        } sheet: {
            sheet
        } title: { scroll in
            StageNavigationText(poster: story.poster, title: story.headline.title, scroll: scroll)
        }
        #if os(iOS)
            .navigationTitle("")
        #else
            .navigationTitle("Home")
            .toolbar(removing: .title)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #endif
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 32) {
            if !story.home.sessions.isEmpty { agents }
            HomePlaySection(play: story.home.play, margin: 24)
            HomeHighlights(story: story, actions: actions)
                .padding(.horizontal, 24)
            if showsLearn {
                VStack(alignment: .leading, spacing: 14) {
                    HomeSectionHeader(title: "Learn") {
                        Button("See all", action: openExplore)
                    }
                    .padding(.horizontal, 24)
                    HomeLessonRail(lessons: story.home.lessons, margin: 24)
                }
            }
        }
    }

    private var agents: some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: "Your agents") {
                Button("See all", action: actions.openLibrary)
            }
            .padding(.horizontal, 24)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(story.home.recentSessions) { session in
                        HomeAgentCard(session: session) { actions.evaluate(session) }
                            .homeAgentMenu(session: session, actions: actions)
                            .homeRunSource(.agent(session.id), cornerRadius: 26)
                    }
                }
            }
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }
}
