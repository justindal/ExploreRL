import SwiftUI

struct EvaluationPicture: View {
    let vm: EvaluateViewModel
    let poster: EnvironmentPoster

    var body: some View {
        if let env = vm.env {
            EnvView(
                env: env, snapshot: vm.renderSnapshot, renderVersion: vm.state.renderVersion
            )
            .stageSky(poster.sky)
        } else {
            StagePosterPicture(poster: poster)
        }
    }
}
