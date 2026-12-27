import Gymnazo
import SwiftUI

#if os(iOS)
import UIKit

struct IOSRootView: View {
    @Bindable var trainViewModel: TrainViewModel
    let envSpecs: [EnvSpec]
    @Binding var selectedTab: AppTab
    @Binding var sessionToEvaluate: SavedSession?
    @Binding var pendingImportURLs: [URL]
    @Binding var environmentToOpen: String?
    let showExploreTab: Bool
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AppStorage(AppPreferenceKeys.showsTabLabels) private var showsTabLabels = true
    @State private var trainNavigation = TrainNavigation()
    @State private var homeNavigation = HomeNavigation()
    @Namespace private var homeRuns

    var body: some View {
        layout
            .readsInterfaceStyle()
            .environment(\.homeRunNamespace, homeRuns)
            .onChange(of: environmentToOpen, initial: true) { _, id in
                guard let id else { return }
                environmentToOpen = nil
                openRun(id)
            }
    }

    private var usesWorkspace: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }

    @ViewBuilder
    private var layout: some View {
        if usesWorkspace {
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
            showExplore: showExploreTab,
            homeNavigation: $homeNavigation
        ) {
            ipadDetail
                .currentRunBar(
                    vm: trainViewModel,
                    isEnabled: showsRunBar,
                    onOpen: { selectedTab == .home ? openHomeRun($0, from: .hero) : openRun($0) }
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
            navigation: $trainNavigation
        )
    }

    private var showsRunBar: Bool {
        switch selectedTab {
        case .home: homeNavigation.run == nil
        case .train: trainNavigation.selectedEnvironmentID == nil
        case .library, .explore, .settings: true
        }
    }

    private var tabLayout: some View {
        TabView(selection: compactTab) {
            Tab(value: AppTab.home) {
                compactHome
                    .currentRunBar(
                        vm: trainViewModel,
                        isEnabled: homeNavigation.run == nil,
                        onOpen: { openHomeRun($0, from: .hero) }
                    )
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
        }
        .tint(AppColor.brand)
    }

    private var compactTab: Binding<AppTab> {
        Binding(get: { selectedTab.compactTab }, set: { selectedTab = $0 })
    }

    private var compactHome: some View {
        NavigationStack(path: $homeNavigation.path) {
            CompactHomeView(
                envSpecs: envSpecs,
                showsLearn: showExploreTab,
                vm: trainViewModel,
                actions: homeActions
            )
            .navigationDestination(for: HomeRoute.self, destination: homePage)
            .exploreDestinations()
        }
        .toolbarVisibility(homeNavigation.run == nil ? .visible : .hidden, for: .tabBar)
    }

    @ViewBuilder
    private func homePage(_ route: HomeRoute) -> some View {
        switch route {
        case .explore: ExploreView(title: "Learn").runBarInset()
        case .settings: SettingsView().runBarInset()
        case .run(let run): homeRunPage(run)
        }
    }

    private func homeRunPage(_ run: HomeRun) -> some View {
        TrainDetailView(id: run.environmentID, vm: trainViewModel) {
            openHomeRun($0, from: .hero)
        }
        .navigationTransition(
            .zoom(
                sourceID: run.returnSource(currentRunID: trainViewModel.currentRunID), in: homeRuns))
    }

    private var libraryView: some View {
        LibraryView(
            externalImportURLs: $pendingImportURLs,
            savedRunCount: trainViewModel.savedRunCount,
            onLoad: { loadSession($0, at: nil) },
            onContinue: { loadSession($0, at: $1) },
            onEvaluate: { sessionToEvaluate = $0 }
        )
    }

    private var homeView: some View {
        NavigationStack(path: $homeNavigation.path) {
            WorkspaceHomeView(
                envSpecs: envSpecs, showsLearn: showExploreTab, vm: trainViewModel,
                actions: homeActions, openExplore: { selectedTab = .explore }
            )
            .navigationDestination(for: HomeRoute.self, destination: homePage)
        }
    }

    private var homeActions: HomeActions {
        HomeActions(
            openEnvironment: { openHomeRun($0, from: $1) },
            openLibrary: { selectedTab = .library },
            continueTraining: { session, source in
                trainViewModel.openSession(session)
                openHomeRun(session.environmentID, from: source)
            },
            evaluate: { sessionToEvaluate = $0 }
        )
    }

    private func openHomeRun(_ id: String, from source: HomeRun.Source) {
        homeNavigation.openRun(id, from: source)
    }

    private func openRun(_ id: String) {
        trainNavigation.selectedEnvironmentID = id
        selectedTab = .train
    }

    private func loadSession(_ session: SavedSession, at step: Int?) {
        trainViewModel.openSession(session, at: step)
        openRun(session.environmentID)
    }
}
#endif
