import Gymnazo
import SwiftUI

#if os(iOS)
    import UIKit
#endif

struct ContentView: View {
    @State private var trainViewModel = TrainViewModel()
    @State private var envSpecs: [EnvSpec] = []
    @State private var selectedTab: AppTab = .home
    @State private var sessionToEvaluate: SavedSession?
    @State private var evaluation = EvaluateViewModel()
    @State private var pendingImportURLs: [URL] = []
    @State private var showOnboarding = false

    #if os(macOS)
        @State private var navigation = TrainNavigation()
    #else
        @Environment(\.scenePhase) private var scenePhase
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
                    selectedTab: $selectedTab,
                    sessionToEvaluate: $sessionToEvaluate,
                    pendingImportURLs: $pendingImportURLs,
                    showExploreTab: showExploreTab
                )
            #endif
        }
        .sheet(item: $sessionToEvaluate) { session in
            SessionEvaluationSheet(session: session, vm: evaluation)
        }
        .onOpenURL { url in
            guard url.pathExtension.lowercased() == "xrlsession" else { return }
            pendingImportURLs.append(url)
            selectedTab = .library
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
            if !hasSeenOnboarding {
                showOnboarding = true
            }
        }
        .onChange(of: showExploreTab) { _, show in
            guard !show else { return }
            #if os(macOS)
                if selectedTab == .explore { selectedTab = .home }
            #else
                if selectedTab == .explore { selectedTab = .train }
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
        }

        @ViewBuilder
        private var macDetail: some View {
            switch selectedTab {
            case .home:
                NavigationStack {
                    WorkspaceHomeView(
                        envSpecs: envSpecs, showsLearn: showExploreTab, vm: trainViewModel,
                        actions: HomeActions(
                            openEnvironment: { id, _ in openRun(id) },
                            openLibrary: { selectedTab = .library },
                            continueTraining: { session, _ in loadSession(session) },
                            evaluate: { sessionToEvaluate = $0 }
                        ),
                        openExplore: { selectedTab = .explore }
                    )
                }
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
                    navigation: $navigation
                )
            case .explore:
                ExploreView()
            case .settings:
                NavigationStack { SettingsView().runBarInset() }
            }
        }

        private var showsRunBar: Bool {
            selectedTab != .train || navigation.selectedEnvironmentID == nil
        }

        private func openRun(_ id: String) {
            navigation.selectedEnvironmentID = id
            selectedTab = .train
        }

        private func loadSession(_ session: SavedSession) {
            trainViewModel.openSession(session)
            openRun(session.environmentID)
        }
    #endif
}

#Preview {
    ContentView()
}
