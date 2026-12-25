import Gymnazo
import SwiftUI

struct TrainingStageHeader: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            TrainingStageTitle(id: id, vm: vm, color: poster.ink, signal: poster.signal)
                .padding(.horizontal, 24)

            preview
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var preview: some View {
        if vm.trainingConfig(for: id).renderDuringTraining {
            EnvView(
                env: env,
                snapshot: vm.renderSnapshots[id],
                renderVersion: state.renderVersion
            )
            .environment(\.previewPinnedTop, 10)
            .frame(maxWidth: .infinity, maxHeight: 340)
            .padding(.horizontal, AppLayout.spacing)
            .padding(.bottom, 12)
            .id(id)
        } else {
            EnvironmentPosterArt(poster: poster)
                .frame(height: 280)
        }
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
