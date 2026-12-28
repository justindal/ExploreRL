import Gymnazo
import SwiftUI

struct WorkspaceSidebar: View {
    let specs: [EnvSpec]
    let showExplore: Bool
    @Bindable var vm: TrainViewModel
    @Binding var selection: WorkspaceDestination

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(tabs) { tab in
                        SidebarTabRow(tab: tab, isSelected: selection.tab == tab) {
                            selection = .tab(tab)
                        }
                    }

                    Text("Environments")
                        .font(.app(.footnote).weight(.medium))
                        .foregroundStyle(AppColor.secondaryInk)
                        .padding(.horizontal, 12)
                        .padding(.top, 22)
                        .padding(.bottom, 4)
                        .accessibilityAddTraits(.isHeader)

                    ForEach(environments, id: \.id) { spec in
                        SidebarEnvironmentRow(
                            id: spec.id,
                            title: spec.title,
                            isSelected: selection.environmentID == spec.id,
                            vm: vm
                        ) {
                            selection = .environment(spec.id)
                        }
                        .id(spec.id)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .onChange(of: selection, initial: true) { _, destination in
                if let id = destination.environmentID { proxy.scrollTo(id) }
            }
        }
        .background(AppColor.paper)
        #if os(macOS)
            .overlay(alignment: .top) { titleBarCover }
        #endif
        .outlined(edge: .trailing)
        .task(id: selection) { await vm.refreshSavedAgents() }
        #if os(macOS)
            .focusable()
            .focusEffectDisabled()
            .onMoveCommand(perform: moveSelection)
        #else
            .toolbar(removing: .title)
        #endif
    }

    private var tabs: [AppTab] {
        [.home, .train, .library, .explore, .settings]
            .filter { showExplore || $0 != .explore }
    }

    private var environments: [EnvSpec] {
        specs.withoutVersionAliases.groupedByCategory
    }

    #if os(macOS)
        /// Keeps scrolled rows from showing under the window buttons on pages that hide the toolbar's background.
        private var titleBarCover: some View {
            Color.clear
                .frame(height: 0)
                .frame(maxWidth: .infinity)
                .background { AppColor.paper.ignoresSafeArea(edges: .top) }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }

        private func moveSelection(_ direction: MoveCommandDirection) {
            let destinations =
                tabs.map(WorkspaceDestination.tab)
                + environments.map { WorkspaceDestination.environment($0.id) }
            guard let index = destinations.firstIndex(of: selection) else { return }
            switch direction {
            case .up where index > 0: selection = destinations[index - 1]
            case .down where index < destinations.count - 1: selection = destinations[index + 1]
            default: break
            }
        }
    #endif
}
