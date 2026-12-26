import Gymnazo
import SwiftUI

struct ModernHomeView: View {
    let envSpecs: [EnvSpec]
    let showsLearn: Bool
    let runID: String?
    @Bindable var vm: TrainViewModel
    let home: HomeViewModel
    let actions: HomeActions

    var body: some View {
        StagePage(poster: poster, pinsHeader: true) {
            HomeHero(
                headline: headline, poster: poster, live: LiveRunStage(id: runID, vm: vm),
                isRendering: runID.map { vm.trainingConfig(for: $0).renderDuringTraining } ?? true,
                openRun: runID.map { id in { actions.openEnvironment(id, .hero) } }
            ) { heroBar }
        } sheet: {
            sheet
        } title: { scroll in
            StageNavigationText(poster: poster, title: headline.title, scroll: scroll)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HomeSettingsLink(color: .primary)
            }
        }
    }

    @ViewBuilder
    private var heroBar: some View {
        if let runID {
            if vm.isFinished(runID) {
                HomeFinishedBar(vm: vm) { actions.openEnvironment(runID, .hero) }
            }
        } else if let session = home.latestSession {
            HomeHeroBar(
                title: "Watch it play",
                detail: "Trained \(session.savedAt.formatted(.relative(presentation: .named))) with \(session.algorithmType.rawValue)",
                action: { actions.evaluate(session) }
            ) {
                HomeHeroPlayButton(title: "Watch") { actions.evaluate(session) }
            }
        } else if let spec = firstSpec {
            HomeHeroBar(
                title: "Start with \(spec.title)",
                detail: spec.description ?? "",
                action: { actions.openEnvironment(spec.id, .hero) }
            ) {
                HomeHeroPlayButton(title: "Start") { actions.openEnvironment(spec.id, .hero) }
            }
        }
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 32) {
            if let run = home.unfinishedRun(besides: runID) {
                section("Pick up where you left off") {
                    HomeContinueCard(run: run) { actions.continueTraining(run, .recentRun) }
                        .homeRunSource(.recentRun, cornerRadius: 30)
                }
            } else if let close = home.closeAgent(besides: runID ?? home.latestSession?.environmentID) {
                section("Almost there") {
                    HomeCloseCard(agent: close) { actions.continueTraining(close.session, .closeAgent) }
                        .homeRunSource(.closeAgent, cornerRadius: 30)
                }
            }
            if !home.sessions.isEmpty {
                agents
            }
            HomePlaySection(play: home.play)
            if let collection = home.collection {
                section("Environments") {
                    HomeCollectionCard(collection: collection) {
                        actions.openEnvironment($0, .environment($0))
                    }
                }
            }
            if let suggestion {
                section("Try next") {
                    HomeSuggestionCard(spec: suggestion) {
                        actions.openEnvironment(suggestion.id, .suggestion)
                    }
                    .homeRunSource(.suggestion, cornerRadius: 30)
                }
            }
            if showsLearn {
                VStack(alignment: .leading, spacing: 14) {
                    HomeSectionHeader(title: "Learn") {
                        NavigationLink("See all", value: HomeRoute.explore)
                    }
                    .padding(.horizontal, AppLayout.spacing)
                    HomeLessonRail(lessons: home.lessons, margin: AppLayout.spacing)
                }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: title)
            content()
        }
        .padding(.horizontal, AppLayout.spacing)
    }

    private var agents: some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: "Your agents") {
                Button("See all", action: actions.openLibrary)
            }
            .padding(.horizontal, AppLayout.spacing)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 12) {
                    ForEach(home.recentSessions) { session in
                        HomeAgentCard(session: session) { actions.evaluate(session) }
                            .homeAgentMenu(session: session, actions: actions)
                            .homeRunSource(.agent(session.id), cornerRadius: 26)
                    }
                }
            }
            .contentMargins(.horizontal, AppLayout.spacing, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private var headline: HomeHeadline {
        if let runID {
            .run(
                named: spec(for: runID)?.title ?? vm.runName(for: runID),
                state: vm.trainingState(for: runID),
                goal: spec(for: runID)?.rewardThreshold, isCompiling: vm.isCompiling(runID))
        } else if let session = home.latestSession {
            .agent(
                named: spec(for: session.environmentID)?.title ?? session.environmentID,
                session: session,
                goal: spec(for: session.environmentID)?.rewardThreshold,
                isBest: home.isBest(session))
        } else {
            .firstRun(startingWith: firstSpec?.title ?? "Cart Pole")
        }
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(
            environmentID: runID ?? home.latestSession?.environmentID ?? "CartPole")
    }

    private var firstSpec: EnvSpec? {
        envSpecs.withoutVersionAliases.first { $0.id.hasPrefix("CartPole") }
    }

    private var suggestion: EnvSpec? {
        let shown = runID ?? (home.sessions.isEmpty ? firstSpec?.id : nil)
        return home.suggestion(in: envSpecs, currentRunID: shown)
    }

    private func spec(for id: String) -> EnvSpec? {
        envSpecs.first { $0.id == id }
    }
}
