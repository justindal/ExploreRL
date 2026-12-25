import Gymnazo
import SwiftUI

#if os(iOS)
import UIKit

struct IOSRootView: View {
    @Bindable var trainViewModel: TrainViewModel
    let envSpecs: [EnvSpec]
    @Binding var selectedTab: AppTab
    @Binding var sessionToLoad: SavedSession?
    @Binding var sessionToEvaluate: SavedSession?
    @Binding var pendingImportURLs: [URL]
    let showExploreTab: Bool
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AppStorage(AppPreferenceKeys.showsTabLabels) private var showsTabLabels = true
    @State private var trainNavigation = TrainNavigation()
    @State private var homePath = NavigationPath()

    var body: some View {
        layout
            .readsInterfaceStyle()
    }

    @ViewBuilder
    private var layout: some View {
        if horizontalSizeClass == .regular && verticalSizeClass == .regular {
            ipadLayout
        } else {
            tabLayout
        }
    }

    private var ipadLayout: some View {
        WorkspaceView(
            trainViewModel: trainViewModel,
            selectedTab: $selectedTab,
            navigation: $trainNavigation,
            envSpecs: envSpecs,
            showExplore: showExploreTab
        ) {
            ipadDetail
                .currentRunBar(
                    vm: trainViewModel,
                    isEnabled: showsRunBar,
                    onOpen: openRun
                )
        }
    }

    @ViewBuilder
    private var ipadDetail: some View {
        switch selectedTab {
        case .home:
            homeView
        case .library:
            libraryView
        case .train:
            trainView
        case .evaluate:
            EvaluateView(
                sessionToLoad: $sessionToEvaluate,
                onGoToLibrary: { selectedTab = .library },
                usesWorkspaceNavigation: true
            )
        case .explore:
            NavigationStack {
                ExploreView()
                    .runBarInset()
                    .exploreDestinations()
            }
        case .settings:
            NavigationStack { SettingsView().runBarInset() }
        }
    }

    private var trainView: some View {
        TrainView(
            viewModel: trainViewModel,
            envSpecs: envSpecs,
            sessionToLoad: $sessionToLoad,
            navigation: $trainNavigation
        )
    }

    private var showsRunBar: Bool {
        selectedTab != .train || trainNavigation.selectedEnvironmentID == nil
    }

    private var tabLayout: some View {
        TabView(selection: compactTab) {
            Tab(value: AppTab.home) {
                compactHome
                    .currentRunBar(vm: trainViewModel, onOpen: openRun)
            } label: {
                CompactTabLabel(tab: .home, systemImage: "house", showsTitle: showsTabLabels)
            }

            Tab(value: AppTab.train) {
                trainView
                    .currentRunBar(
                        vm: trainViewModel,
                        isEnabled: trainNavigation.selectedEnvironmentID == nil,
                        onOpen: openRun
                    )
            } label: {
                CompactTabLabel(tab: .train, systemImage: "waveform", showsTitle: showsTabLabels)
            }

            Tab(value: AppTab.library) {
                libraryView
                    .currentRunBar(vm: trainViewModel, onOpen: openRun)
            } label: {
                CompactTabLabel(tab: .library, systemImage: "archivebox", showsTitle: showsTabLabels)
            }

            Tab(value: AppTab.evaluate) {
                makeEvaluateView {
                    selectedTab = .library
                }
                .currentRunBar(vm: trainViewModel, onOpen: openRun)
            } label: {
                CompactTabLabel(tab: .evaluate, systemImage: "play.circle", showsTitle: showsTabLabels)
            }
        }
        .tint(AppColor.brand)
    }

    private var compactTab: Binding<AppTab> {
        Binding(get: { selectedTab.compactTab }, set: { selectedTab = $0 })
    }

    private var compactHome: some View {
        NavigationStack(path: $homePath) {
            CompactHomeView(
                envSpecs: envSpecs,
                showsLearn: showExploreTab,
                vm: trainViewModel,
                actions: homeActions
            )
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .explore: ExploreView(title: "Learn").runBarInset()
                case .settings: SettingsView().runBarInset()
                }
            }
            .exploreDestinations()
        }
    }

    private var libraryView: some View {
        LibraryView(
            externalImportURLs: $pendingImportURLs,
            onLoad: loadSession,
            onEvaluate: evaluateSession
        )
    }

    private var homeView: some View {
        WorkspaceHomeView(
            envSpecs: envSpecs, showsLearn: showExploreTab, vm: trainViewModel,
            actions: homeActions, openExplore: { selectedTab = .explore }
        )
    }

    private var homeActions: HomeActions {
        HomeActions(
            openEnvironment: openRun,
            openLibrary: { selectedTab = .library },
            continueTraining: loadSession,
            evaluate: evaluateSession
        )
    }

    private func openRun(_ id: String) {
        trainNavigation.selectedEnvironmentID = id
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

    private func makeEvaluateView(onGoToLibrary: @escaping () -> Void) -> some View {
        EvaluateView(sessionToLoad: $sessionToEvaluate, onGoToLibrary: onGoToLibrary)
    }
}
#endif
