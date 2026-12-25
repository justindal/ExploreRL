import Gymnazo
import SwiftUI

struct EnvironmentListView: View {
    let specs: [EnvSpec]
    @Bindable var vm: TrainViewModel
    @AppStorage(AppPreferenceKeys.interfaceStyle) private var style = InterfaceStyle.posters
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var searchText = ""

    var body: some View {
        ScrollView {
            switch style {
            case .posters: posters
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
        .searchable(text: $searchText, prompt: "Search environments")
        .task { vm.refreshSavedBestRewards() }
    }

    private var posters: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let spec = currentSpec, searchText.isEmpty {
                NavigationLink(value: spec.id) {
                    LiveRunCard(id: spec.id, title: spec.title, vm: vm)
                }
                .overlay(alignment: .bottomTrailing) {
                    if LiveRunStage(id: spec.id, vm: vm)?.showsEnvironment == true {
                        LiveHeroToggle(poster: EnvironmentPoster(environmentID: spec.id))
                            .padding(12)
                    }
                }
                Text("All environments")
                    .font(.app(.title3).bold())
                    .foregroundStyle(AppColor.ink)
                    .padding(.top, 10)
                    .padding(.leading, 8)
            }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(visibleSpecs, id: \.id) { spec in
                    NavigationLink(value: spec.id) {
                        EnvironmentPosterTile(
                            environmentID: spec.id, title: spec.title, detail: detail(for: spec.id)
                        )
                    }
                }
            }
        }
        .buttonStyle(.plain)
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

    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize { return [GridItem(.flexible())] }
        if horizontalSizeClass == .regular { return [GridItem(.adaptive(minimum: 190), spacing: 12)] }
        return [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
    }

    private var visibleSpecs: [EnvSpec] {
        specs.withoutVersionAliases.groupedByCategory.filter { $0.matchesSearch(searchText) }
    }

    private var currentSpec: EnvSpec? {
        vm.currentRunID.flatMap { id in specs.first { $0.id == id } }
    }

    private func detail(for id: String) -> String {
        switch vm.trainingState(for: id).status {
        case .training: return "Learning now"
        case .paused: return "Paused"
        case .idle, .completed, .failed: break
        }
        return vm.bestRewardSummary(for: id)
    }
}
