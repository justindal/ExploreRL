import Gymnazo
import SwiftUI

struct TrainingStageView: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel
    let onEditSettings: () -> Void
    let onEvaluate: () -> Void

    var body: some View {
        StagePage(
            poster: poster,
            progress: vm.runProgress(for: id) ?? 0,
            pinsHeader: true, fillsBackground: false
        ) {
            TrainingStageHeader(id: id, env: env, vm: vm)
        } sheet: {
            TrainingRunDetails(
                id: id, env: env, vm: vm, onEditSettings: onEditSettings, onEvaluate: onEvaluate)
        } title: { scroll in
            StageNavigationTitle(
                poster: poster, title: vm.runName(for: id), activity: vm.runActivity(for: id),
                reward: state.meanReward, isSolved: vm.isSolved(id), scroll: scroll)
        }
        .task { await vm.refreshSavedAgents() }
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}

extension View {
    @ViewBuilder
    func withoutTopEdgeEffect() -> some View {
        if #available(iOS 26, macOS 26, *) {
            scrollEdgeEffectHidden(true, for: .top)
        } else {
            self
        }
    }
}
