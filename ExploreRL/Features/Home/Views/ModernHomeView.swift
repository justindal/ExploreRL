import Gymnazo
import SwiftUI

struct ModernHomeView: View {
    let envSpecs: [EnvSpec]
    let showsLearn: Bool
    let runID: String?
    @Bindable var vm: TrainViewModel
    let home: HomeViewModel
    let actions: HomeActions
    @State private var heroHeight = 0.0
    @State private var scroll = StageScrollState()

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HomeHero(
                    headline: headline, poster: poster, live: LiveRunStage(id: runID, vm: vm),
                    openRun: actions.openEnvironment
                ) { heroBar }
                    .onGeometryChange(for: Double.self) { $0.size.height } action: {
                        heroHeight = $0 - HomeHero<EmptyView>.sheetOverlap
                    }
                sheet
                    .padding(.top, -HomeHero<EmptyView>.sheetOverlap)
            }
        }
        .onScrollGeometryChange(for: StageScrollState.self) { [heroHeight] geometry in
            StageScrollState(
                offset: geometry.contentOffset.y + geometry.contentInsets.top,
                headerHeight: heroHeight
            )
        } action: { _, state in
            scroll = state
        }
        .withoutTopEdgeEffect()
        .overlay(alignment: .top) {
            StageNavigationBackground(poster: poster, progress: 0, scroll: scroll)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(headline.title)
                    .font(.app(.headline))
                    .foregroundStyle(navigationInk)
                    .lineLimit(1)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .opacity(scroll.title)
                    .accessibilityHidden(scroll.title == 0)
            }
            ToolbarItem(placement: .primaryAction) {
                HomeSettingsLink(color: navigationInk)
            }
        }
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(navigationColorScheme, for: .navigationBar)
        #endif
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
        VStack(alignment: .leading, spacing: 28) {
            if !home.sessions.isEmpty {
                agents
            }
            if let suggestion {
                VStack(alignment: .leading, spacing: 14) {
                    HomeSectionHeader(title: "Try next")
                    HomeSuggestionCard(spec: suggestion) { actions.openEnvironment(suggestion.id) }
                }
                .padding(.horizontal, AppLayout.spacing)
            }
            if showsLearn {
                VStack(alignment: .leading, spacing: 14) {
                    HomeSectionHeader(title: "Learn") {
                        NavigationLink("See all", value: HomeRoute.explore)
                    }
                    NavigationLink(value: ExploreItem.rlLoop) { HomeLearnCard(item: .rlLoop) }
                        .buttonStyle(.plain)
                }
                .padding(.horizontal, AppLayout.spacing)
            }
        }
        .padding(.vertical, 26)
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
                goal: spec(for: runID)?.rewardThreshold)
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

    private var isOverSheet: Bool { scroll.sheet > 0.5 }

    private var navigationInk: Color { isOverSheet ? AppColor.ink : poster.ink }

    private var navigationColorScheme: ColorScheme? {
        isOverSheet ? nil : (poster.usesDarkInk ? .light : .dark)
    }

    private func spec(for id: String) -> EnvSpec? {
        envSpecs.first { $0.id == id }
    }
}
