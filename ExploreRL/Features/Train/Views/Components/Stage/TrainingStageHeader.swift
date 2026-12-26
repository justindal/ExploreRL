import Gymnazo
import SwiftUI

struct TrainingStageHeader: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel

    var body: some View {
        StageHeader(poster: poster, isFolded: !isRendering) {
            picture
        } details: {
            TrainingStageTitle(id: id, vm: vm, color: poster.ink, signal: poster.signal)
                .stageTitle()
        }
    }

    private var picture: some View {
        EnvView(
            env: env,
            snapshot: vm.renderSnapshots[id],
            renderVersion: vm.trainingState(for: id).renderVersion
        )
        .id(id)
        .stageSky(poster.sky)
    }

    private var isRendering: Bool { vm.trainingConfig(for: id).renderDuringTraining }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
