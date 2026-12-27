import SwiftUI

struct SessionFacts: View {
    let session: SavedSession
    let state: TrainingState
    var showsLosses = true

    var body: some View {
        FactGrid {
            FactView("Trained", "\(percentTrained)")
            if let stop = state.currentEarlyStop {
                FactView("Stopped early", stop.title)
            }
            FactView("Steps", state.currentTimestep.formatted())
            FactView("Episodes", state.episodeCount.formatted())
            FactView("Best", session.results.bestReward, digits: 1)
            FactView("Episode length", state.meanEpisodeLength, digits: 0)
            if let rate = state.explorationRate, rate.isFinite {
                FactView("Exploring", rate.formatted(.percent.precision(.fractionLength(1))))
            }
            if showsLosses {
                loss("Loss", state.lossHistory)
                loss("Critic loss", state.criticLossHistory)
                loss("Actor loss", state.actorLossHistory)
                loss("Entropy", state.entropyCoefHistory)
                loss("Q-value", state.qValueHistory)
            }
        }
    }

    @ViewBuilder
    private func loss(_ title: String, _ history: [Double]) -> some View {
        if let value = history.last, value.isFinite {
            FactView(title, value.formatted(.number.precision(.significantDigits(1...3))))
        }
    }

    private var percentTrained: String {
        state.progress(totalTimesteps: session.trainingConfig.totalTimesteps)
            .formatted(.percent.precision(.fractionLength(0)))
    }
}
