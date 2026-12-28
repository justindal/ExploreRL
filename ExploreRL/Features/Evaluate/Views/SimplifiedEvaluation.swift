import SwiftUI

struct SimplifiedEvaluation: View {
    let session: SavedSession
    let vm: EvaluateViewModel
    let saving: EvaluationSaving?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 14) {
                    if !vm.state.renderEnabled {
                        EnvironmentPosterArt(poster: poster)
                            .frame(width: 76, height: 76)
                            .outlinedClip(in: .rect(cornerRadius: 19, style: .continuous))
                    }
                    EvaluationTitle(session: session, font: .app(.title2).bold())
                        .foregroundStyle(AppColor.ink)
                }
                .padding(.horizontal, 20)
                if vm.state.renderEnabled {
                    StageBanner(poster: poster) { EvaluationPicture(vm: vm, poster: poster) }
                        .padding(.horizontal, AppLayout.spacing)
                }
                EvaluationDetails(session: session, vm: vm, saving: saving)
            }
            .padding(.vertical, 8)
        }
        .environment(\.previewMaximumScale, 3)
        .navigationTitle("Evaluate")
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: session.environmentID) }
}
