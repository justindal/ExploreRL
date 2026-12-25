import Gymnazo
import SwiftUI

struct ModernWorkspaceHome: View {
    let story: HomeStory
    let showsLearn: Bool
    let actions: HomeActions
    let openExplore: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HomeHero(
                    headline: story.headline, poster: story.poster,
                    live: LiveRunStage(id: story.runID, vm: story.vm),
                    openRun: actions.openEnvironment
                ) {
                    WorkspaceHeroBar(story: story, actions: actions)
                        .frame(maxWidth: 440)
                }
                sheet
                    .padding(.top, -HomeHero<EmptyView>.sheetOverlap)
            }
        }
        #if os(iOS)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
        #else
            .navigationTitle("Home")
            .toolbar(removing: .title)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #endif
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 32) {
            if !story.home.sessions.isEmpty { agents }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 320), spacing: 24, alignment: .top)],
                alignment: .leading, spacing: 32
            ) {
                if let suggestion = story.suggestion {
                    VStack(alignment: .leading, spacing: 14) {
                        HomeSectionHeader(title: "Try next")
                        HomeSuggestionCard(spec: suggestion) {
                            actions.openEnvironment(suggestion.id)
                        }
                    }
                }
                if showsLearn { lessons }
            }
            .padding(.horizontal, 24)
        }
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppColor.paper,
            in: .rect(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)
        )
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
                    }
                }
            }
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private var lessons: some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: "Learn") {
                Button("See all", action: openExplore)
            }
            NavigationLink(value: ExploreItem.rlLoop) { HomeLearnCard(item: .rlLoop) }
                .buttonStyle(.plain)
            NavigationLink(value: ExploreItem.returns) {
                HomeLearnRow(item: .returns)
                    .padding(.horizontal, 18)
                    .background(AppColor.surface, in: .rect(cornerRadius: 26, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }
}
