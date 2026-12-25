import Gymnazo
import SwiftUI

struct WorkspaceView<Detail: View>: View {
    @Bindable var trainViewModel: TrainViewModel
    @Binding var selectedTab: AppTab
    @Binding var navigation: TrainNavigation
    let envSpecs: [EnvSpec]
    let showExplore: Bool
    @ViewBuilder let detail: Detail

    var body: some View {
        NavigationSplitView {
            WorkspaceSidebar(
                specs: envSpecs,
                showExplore: showExplore,
                vm: trainViewModel,
                selection: selection
            )
            #if os(macOS)
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 320)
            #else
                .navigationSplitViewColumnWidth(min: 240, ideal: 270, max: 340)
            #endif
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        .tint(AppColor.brand)
    }

    private var selection: Binding<WorkspaceDestination> {
        Binding(
            get: {
                WorkspaceDestination(tab: selectedTab, environmentID: navigation.selectedEnvironmentID)
            },
            set: { destination in
                selectedTab = destination.tab
                if destination.tab == .train {
                    navigation.selectedEnvironmentID = destination.environmentID
                }
            }
        )
    }
}
