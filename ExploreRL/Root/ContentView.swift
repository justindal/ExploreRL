import Gymnazo
import SwiftUI

#if os(iOS)
    import UIKit
#endif

struct ContentView: View {
    @State private var trainViewModel = TrainViewModel()
    @State private var envSpecs: [EnvSpec] = []
    @State private var sessionToLoad: SavedSession?
    @State private var sessionToEvaluate: SavedSession?
    @State private var evaluation = EvaluateViewModel()
    @State private var pendingImportURLs: [URL] = []
    @State private var environmentToOpen: String?

    #if os(macOS)
        @State private var selectedTab: AppTab = .home
        @State private var navigation = TrainNavigation()
        @SceneStorage("sidebarDestination") private var storedDestination = "home"
    #else
        @Environment(\.scenePhase) private var scenePhase
        @SceneStorage("selectedTab") private var selectedTab: AppTab = .home
        @State private var selectedIPadTab: AppTab = .home

        private var mobileTab: Binding<AppTab> {
            UIDevice.current.userInterfaceIdiom == .pad ? $selectedIPadTab : $selectedTab
        }
    #endif

    @AppStorage(AppPreferenceKeys.showExploreTab) private var showExploreTab = true
    @AppStorage(AppPreferenceKeys.hasSeenOnboarding) private var hasSeenOnboarding = false

    var body: some View {
        ZStack {
            if hasSeenOnboarding {
                mainContent
                    .transition(
                        .asymmetric(
                            insertion: .identity,
                            removal: .opacity.animation(.linear(duration: 0.05).delay(0.45))))
            } else {
                OnboardingView(result: onboardingResult, onFinish: finishOnboarding)
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .animation(.smooth(duration: 0.45), value: hasSeenOnboarding)
        .sheet(item: $sessionToEvaluate) { session in
            SessionEvaluationSheet(session: session, vm: evaluation)
        }
        .onOpenURL { url in
            guard url.pathExtension.lowercased() == "xrlsession" else { return }
            hasSeenOnboarding = true
            pendingImportURLs.append(url)
            #if os(macOS)
                selectedTab = .library
            #else
                mobileTab.wrappedValue = .library
            #endif
        }
        .environment(
            \.environmentTitles,
            Dictionary(envSpecs.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        )
        .environment(
            \.environmentGoals,
            Dictionary(
                envSpecs.compactMap { spec in spec.rewardThreshold.map { (spec.id, Double($0)) } },
                uniquingKeysWith: { first, _ in first })
        )
        .task {
            envSpecs = await Gymnazo.registry().values.sorted { $0.id < $1.id }
        }
        .onAppear {
            #if os(macOS)
                restoreDestination()
            #endif
        }
        .onChange(of: showExploreTab) { _, show in
            guard !show else { return }
            #if os(macOS)
                if selectedTab == .explore { selectedTab = .home }
            #else
                if mobileTab.wrappedValue == .explore {
                    mobileTab.wrappedValue = .train
                }
            #endif
        }
        #if os(iOS)
            .onChange(of: scenePhase, initial: true) { _, phase in
                trainViewModel.setTrainingActive(phase == .active)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                trainViewModel.setTrainingActive(false)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                trainViewModel.setTrainingActive(true)
            }
        #endif
    }

    private var mainContent: some View {
        Group {
            #if os(macOS)
                macLayout
            #else
                IOSRootView(
                    trainViewModel: trainViewModel,
                    envSpecs: envSpecs,
                    selectedTab: mobileTab,
                    sessionToLoad: $sessionToLoad,
                    sessionToEvaluate: $sessionToEvaluate,
                    pendingImportURLs: $pendingImportURLs,
                    environmentToOpen: $environmentToOpen,
                    showExploreTab: showExploreTab
                )
            #endif
        }
    }

    private func onboardingResult(for environment: FirstEnvironment) -> OnboardingResult {
        .picking(
            environment.id,
            status: trainViewModel.trainingState(for: environment.id).status,
            policy: trainViewModel.trainingPolicy(for: environment.id)
        )
    }

    private func finishOnboarding(_ result: OnboardingResult) async {
        if let id = result.environmentID {
            await trainViewModel.loadEnv(id: id)
            if case .train = result, trainViewModel.env(for: id) != nil {
                trainViewModel.startTraining(for: id)
            }
        }
        #if os(macOS)
            navigation.selectedEnvironmentID = result.environmentID
            selectedTab = result.tab
            storedDestination = destination.storageKey
        #else
            environmentToOpen = result.environmentID
            mobileTab.wrappedValue = result.tab
        #endif
        hasSeenOnboarding = true
    }

    // MARK: - macOS Layout

    #if os(macOS)
        private var macLayout: some View {
            WorkspaceView(
                trainViewModel: trainViewModel,
                selectedTab: $selectedTab,
                navigation: $navigation,
                envSpecs: envSpecs,
                showExplore: showExploreTab
            ) {
                macDetail
                    .currentRunBar(
                        vm: trainViewModel,
                        isEnabled: showsRunBar,
                        onOpen: openRun
                    )
            }
            .readsInterfaceStyle()
            .onChange(of: destination) { _, newValue in
                storedDestination = newValue.storageKey
            }
        }

        @ViewBuilder
        private var macDetail: some View {
            switch selectedTab {
            case .home:
                WorkspaceHomeView(
                    envSpecs: envSpecs, showsLearn: showExploreTab, vm: trainViewModel,
                    actions: HomeActions(
                        openEnvironment: openRun, openLibrary: { selectedTab = .library },
                        continueTraining: loadSession, evaluate: { sessionToEvaluate = $0 }
                    ),
                    openExplore: { selectedTab = .explore }
                )
            case .library:
                LibraryView(
                    externalImportURLs: $pendingImportURLs,
                    onLoad: loadSession,
                    onEvaluate: { sessionToEvaluate = $0 }
                )
            case .train:
                TrainView(
                    viewModel: trainViewModel,
                    envSpecs: envSpecs,
                    sessionToLoad: $sessionToLoad,
                    navigation: $navigation
                )
            case .explore:
                ExploreView()
            case .settings:
                NavigationStack { SettingsView().runBarInset() }
            }
        }

        private var showsRunBar: Bool {
            destination.environmentID == nil
        }

        private var destination: WorkspaceDestination {
            WorkspaceDestination(tab: selectedTab, environmentID: navigation.selectedEnvironmentID)
        }

        private func restoreDestination() {
            guard let stored = WorkspaceDestination(storageKey: storedDestination),
                showExploreTab || stored != .tab(.explore)
            else { return }
            selectedTab = stored.tab
            navigation.selectedEnvironmentID = stored.environmentID
        }

        private func openRun(_ id: String) {
            navigation.selectedEnvironmentID = id
            selectedTab = .train
        }

        private func loadSession(_ session: SavedSession) {
            sessionToLoad = session
            selectedTab = .train
        }
    #endif
}

#Preview {
    ContentView()
}
