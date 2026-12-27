import SwiftUI

struct ModernEvaluation: View {
    let session: SavedSession
    let vm: EvaluateViewModel
    let saving: EvaluationSaving?
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        StagePage(
            poster: poster, progress: vm.state.progress, pinsHeader: true, fillsBackground: false
        ) {
            StageHeader(poster: poster, isFolded: !vm.state.renderEnabled) {
                EvaluationPicture(vm: vm, poster: poster)
            } details: {
                EvaluationTitle(session: session)
                    .stageTitle()
            }
        } sheet: {
            EvaluationDetails(session: session, vm: vm, saving: saving)
        } title: { scroll in
            StageNavigationTitle(
                poster: poster, title: session.name, activity: activity,
                reward: vm.state.meanReward, scroll: scroll)
        }
    }

    private var activity: String {
        session.trainedDescription(
            environmentTitle: environmentTitles[session.environmentID] ?? session.environmentID)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: session.environmentID) }
}
