import Gymnazo
import SwiftUI

struct TrainingStageHeader: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel

    var body: some View {
        StageHeader(poster: poster) {
            picture
        } details: {
            TrainingStageTitle(id: id, vm: vm, color: poster.ink, signal: poster.signal)
                .stageTitle()
        }
    }

    @ViewBuilder
    private var picture: some View {
        if vm.trainingConfig(for: id).renderDuringTraining {
            EnvView(
                env: env,
                snapshot: vm.renderSnapshots[id],
                renderVersion: vm.trainingState(for: id).renderVersion
            )
            .id(id)
            .stageSky(poster.sky)
        } else {
            StagePosterPicture(poster: poster)
        }
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
