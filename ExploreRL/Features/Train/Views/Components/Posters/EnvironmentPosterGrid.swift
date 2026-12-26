import Gymnazo
import SwiftUI

struct EnvironmentPosterGrid: View {
    let specs: [EnvSpec]
    @Bindable var vm: TrainViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(specs, id: \.id) { spec in
                NavigationLink(value: spec.id) {
                    EnvironmentPosterTile(
                        environmentID: spec.id, title: spec.title, detail: detail(for: spec.id),
                        isSolved: vm.hasSolution(for: spec.id)
                    )
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize { return [GridItem(.flexible())] }
        if horizontalSizeClass == .regular { return [GridItem(.adaptive(minimum: 190), spacing: 12)] }
        return [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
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
