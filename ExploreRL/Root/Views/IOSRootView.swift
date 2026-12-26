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
            .onChange(of: usesWorkspace) { _, isWorkspace in
                guard isWorkspace, let run = homeNavigation.run else { return }
                homeNavigation.closeRun()
                openRun(run.environmentID)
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
        selectedTab != .train || trainNavigation.selectedEnvironmentID == nil
    }

    private var tabLayout: some View {
        TabView(selection: compactTab) {
            Tab(value: AppTab.home) {
                compactHome
                    .currentRunBar(
                        vm: trainViewModel,
                        isEnabled: homeNavigation.run == nil,
                        onOpen: { homeNavigation.openRun($0, from: .hero) }
                    )
                    .environment(\.homeRunNamespace, homeRuns)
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
                actions: compactHomeActions
            )
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .explore: ExploreView(title: "Learn").runBarInset()
                case .settings: SettingsView().runBarInset()
                case .run(let run): homeRunPage(run)
                }
            }
            .exploreDestinations()
        }
        .toolbarVisibility(homeNavigation.run == nil ? .visible : .hidden, for: .tabBar)
    }

    private func homeRunPage(_ run: HomeRun) -> some View {
        TrainDetailView(id: run.environmentID, vm: trainViewModel) {
            homeNavigation.openRun($0, from: .hero)
        }
        .navigationTransition(
            .zoom(
                sourceID: run.returnSource(currentRunID: trainViewModel.currentRunID), in: homeRuns))
    }

    private var libraryView: some View {
        LibraryView(
            externalImportURLs: $pendingImportURLs,
            onLoad: loadSession,
            onEvaluate: { sessionToEvaluate = $0 }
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
            openEnvironment: { id, _ in openRun(id) },
            openLibrary: { selectedTab = .library },
            continueTraining: { session, _ in loadSession(session) },
            evaluate: { sessionToEvaluate = $0 }
        )
    }

    private var compactHomeActions: HomeActions {
        HomeActions(
            openEnvironment: { homeNavigation.openRun($0, from: $1) },
            openLibrary: { selectedTab = .library },
            continueTraining: { session, source in
                trainViewModel.openSession(session)
                homeNavigation.openRun(session.environmentID, from: source)
            },
            evaluate: { sessionToEvaluate = $0 }
        )
    }

    private func openRun(_ id: String) {
        withAnimation(.smooth(duration: 0.35)) {
            trainNavigation.selectedEnvironmentID = id
            selectedTab = .train
        }
    }

    private func loadSession(_ session: SavedSession) {
        trainViewModel.openSession(session)
        openRun(session.environmentID)
    }
}
#endif
