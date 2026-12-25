import SwiftUI

struct TrainingFactsView: View {
    let id: String
    @Bindable var vm: TrainViewModel

    var body: some View {
        FactGrid {
            FactView("Best", state.rewardHistory.max(), digits: 1)
            FactView("Episode length", state.meanEpisodeLength, digits: 0)
            if let rate = state.explorationRate {
                FactView("Exploring", rate.formatted(.percent.precision(.fractionLength(1))))
            } else {
                FactView("Episodes", state.episodeCount.formatted())
            }
            FactView("Elapsed", formatTime(vm.activeTrainingElapsed(for: id)))
            FactView("Steps/min", Int(vm.trainingSpeed(for: id).rounded()).formatted())
        }
    }

    private var state: TrainingState { vm.trainingState(for: id) }
}
