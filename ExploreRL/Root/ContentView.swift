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
    @State private var pendingImportURLs: [URL] = []
    @State private var showOnboarding = false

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
                    showExploreTab: showExploreTab
                )
            #endif
        }
        .onOpenURL { url in
            guard url.pathExtension.lowercased() == "xrlsession" else { return }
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
            if !hasSeenOnboarding {
                showOnboarding = true
            }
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
            .fullScreenCover(isPresented: $showOnboarding) {
                OnboardingView(pages: OnboardingItem.pages) {
                    hasSeenOnboarding = true
                    showOnboarding = false
                }
                .interactiveDismissDisabled()
            }
        #else
            .sheet(isPresented: $showOnboarding) {
                OnboardingView(pages: OnboardingItem.pages) {
                    hasSeenOnboarding = true
                    showOnboarding = false
                }
                .frame(minWidth: 900, minHeight: 700)
            }
        #endif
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
                        continueTraining: loadSession, evaluate: evaluateSession
                    ),
                    openExplore: { selectedTab = .explore }
                )
            case .library:
                LibraryView(
                    externalImportURLs: $pendingImportURLs,
                    onLoad: loadSession,
                    onEvaluate: evaluateSession
                )
            case .train:
                TrainView(
                    viewModel: trainViewModel,
                    envSpecs: envSpecs,
                    sessionToLoad: $sessionToLoad,
                    navigation: $navigation
                )
            case .evaluate:
                EvaluateView(
                    sessionToLoad: $sessionToEvaluate,
                    onGoToLibrary: { selectedTab = .library },
                    usesWorkspaceNavigation: true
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

        private func evaluateSession(_ session: SavedSession) {
            sessionToEvaluate = session
            selectedTab = .evaluate
        }
    #endif
}

#Preview {
    ContentView()
}
