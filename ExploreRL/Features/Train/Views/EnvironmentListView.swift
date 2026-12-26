import Gymnazo
import SwiftUI

struct EnvironmentListView: View {
    let specs: [EnvSpec]
    @Bindable var vm: TrainViewModel
    let openRun: (String) -> Void
    @AppStorage(AppPreferenceKeys.interfaceStyle) private var style = InterfaceStyle.posters
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var searchText = ""

    var body: some View {
        content
            .modify(if: !hasSearchField) {
                $0.searchable(text: $searchText, prompt: "Search environments")
            }
            .task { await vm.refreshSavedAgents() }
    }

    @ViewBuilder
    private var content: some View {
        if let run = headerRun {
            CurrentRunListView(
                run: run, specs: visibleSpecs, vm: vm, searchText: $searchText, openRun: openRun)
        } else {
            ScrollView {
                switch style {
                case .posters: EnvironmentPosterGrid(specs: visibleSpecs, vm: vm)
                case .simplified: simplifiedList
                }
            }
            .contentMargins(.all, margins, for: .scrollContent)
            .background(AppColor.paper)
            .overlay {
                if visibleSpecs.isEmpty && !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
    }

    private var simplifiedList: some View {
        LazyVStack(spacing: 0) {
            ForEach(visibleSpecs, id: \.id) { spec in
                NavigationLink(value: spec.id) {
                    SimplifiedEnvironmentRow(
                        environmentID: spec.id,
                        title: spec.title,
                        summary: spec.description ?? "",
                        reward: vm.bestReward(for: spec.id),
                        isSolved: vm.hasSolution(for: spec.id),
                        state: vm.trainingState(for: spec.id),
                        totalTimesteps: vm.trainingConfig(for: spec.id).totalTimesteps
                    )
                }
                if spec.id != visibleSpecs.last?.id {
                    Divider().padding(.leading, 90)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var margins: EdgeInsets {
        horizontalSizeClass == .regular
            ? EdgeInsets(top: 16, leading: 24, bottom: 24, trailing: 24)
            : EdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16)
    }

    private var visibleSpecs: [EnvSpec] {
        specs.withoutVersionAliases.groupedByCategory.filter { $0.matchesSearch(searchText) }
    }

    private var hasSearchField: Bool { horizontalSizeClass == .compact && headerRun != nil }

    private var headerRun: EnvSpec? {
        guard style == .posters, horizontalSizeClass == .compact || searchText.isEmpty else {
            return nil
        }
        return vm.currentRunID.flatMap { id in specs.first { $0.id == id } }
    }
}
