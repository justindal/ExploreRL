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
                openRun: runID.map { id in { actions.openEnvironment(id) } }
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
        if runID != nil {
            EmptyView()
        } else if let session = home.sessions.first {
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
                action: { actions.openEnvironment(spec.id) }
            ) {
                HomeHeroPlayButton(title: "Start") { actions.openEnvironment(spec.id) }
            }
        }
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 32) {
            if let close {
                section("Almost there") {
                    HomeCloseCard(agent: close, title: title(for: close.session.environmentID)) {
                        actions.continueTraining(close.session)
                    }
                }
            }
            if !home.sessions.isEmpty {
                agents
            }
            if !home.sessions.isEmpty {
                section("Environments") {
                    HomeCollectionCard(
                        collection: HomeCollection(specs: envSpecs, sessions: home.sessions),
                        onOpen: actions.openEnvironment)
                }
            }
            if let week = home.week {
                section("This week") { HomeWeekCard(week: week) }
            }
            if let suggestion {
                section("Try next") {
                    HomeSuggestionCard(spec: suggestion) { actions.openEnvironment(suggestion.id) }
                }
            }
            if showsLearn {
                lessons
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

    private var lessons: some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: "Learn") {
                NavigationLink("See all", value: HomeRoute.explore)
            }
            .padding(.horizontal, AppLayout.spacing)
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(
                        Array(HomeLesson.picks(for: home.sessions, title: title(for:)).enumerated()),
                        id: \.element.id
                    ) { index, lesson in
                        NavigationLink(value: lesson.item) {
                            HomeLessonCard(lesson: lesson, index: index)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .contentMargins(.horizontal, AppLayout.spacing, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private var close: HomeCloseAgent? {
        HomeCloseAgent.closest(in: home.sessions.filter { $0.id != heroSession?.id }) {
            spec(for: $0)?.rewardThreshold
        }
    }

    private var heroSession: SavedSession? { runID == nil ? home.sessions.first : nil }

    private func title(for id: String) -> String { spec(for: id)?.title ?? id }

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
        } else if let session = home.sessions.first {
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
            environmentID: runID ?? home.sessions.first?.environmentID ?? "CartPole")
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
