import Gymnazo
import SwiftUI

#if os(iOS)
    import UIKit
#endif

struct ContentView: View {
    @State private var trainViewModel = TrainViewModel(autoSaveTiming: .standard)
    @State private var envSpecs: [EnvSpec] = []
    @State private var selectedTab: AppTab = .home
    @State private var sessionToEvaluate: SavedSession?
    @State private var evaluation = EvaluateViewModel()
    @State private var pendingImportURLs: [URL] = []
    @State private var environmentToOpen: String?
    @State private var presets = PresetsViewModel()
    @State private var importError: String?

    #if os(macOS)
        @State private var navigation = TrainNavigation()
    #else
        @Environment(\.scenePhase) private var scenePhase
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
        .presentsPlay()
        .presentsWatch()
        .presentsPresets(train: trainViewModel) { id in
            open(id)
            selectedTab = .train
        }
        .environment(presets)
        .errorAlert($importError)
        .onOpenURL(perform: importFile)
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
        .onChange(of: showExploreTab) { _, show in
            guard !show else { return }
            #if os(macOS)
                if selectedTab == .explore { selectedTab = .home }
            #else
                if selectedTab == .explore { selectedTab = .train }
            #endif
        }
        #if os(macOS)
            .onAppear { QuitDelegate.saveBeforeQuitting(trainViewModel) }
        #endif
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
                    selectedTab: $selectedTab,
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

    private func open(_ environmentID: String?) {
        #if os(macOS)
            navigation.selectedEnvironmentID = environmentID
        #else
            environmentToOpen = environmentID
        #endif
    }

    private func importFile(_ url: URL) {
        switch url.pathExtension.lowercased() {
        case "xrlsession":
            pendingImportURLs.append(url)
        case EnvironmentPreset.fileExtension:
            Task {
                do {
                    presets.presetToShow = try await presets.importPreset(from: url).id
                } catch {
                    importError = error.localizedDescription
                }
            }
        default:
            return
        }
        hasSeenOnboarding = true
        selectedTab = .library
    }

    private func finishOnboarding(_ result: OnboardingResult) async {
        if let id = result.environmentID {
            await trainViewModel.loadEnv(id: id)
            if case .train = result, trainViewModel.env(for: id) != nil {
                trainViewModel.startTraining(for: id)
            }
        }
        open(result.environmentID)
        selectedTab = result.tab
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
                            continueTraining: { session, _ in loadSession(session, at: nil) },
                            evaluate: { sessionToEvaluate = $0 }
                        ),
                        openExplore: { selectedTab = .explore }
                    )
                }
            case .library:
                LibraryView(
                    externalImportURLs: $pendingImportURLs,
                    savedRunCount: trainViewModel.savedRunCount,
                    onLoad: { loadSession($0, at: nil) },
                    onContinue: { loadSession($0, at: $1) },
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

        private func loadSession(_ session: SavedSession, at step: Int?) {
            trainViewModel.openSession(session, at: step)
            openRun(session.environmentID)
        }
    #endif
}

#Preview {
    ContentView()
}
