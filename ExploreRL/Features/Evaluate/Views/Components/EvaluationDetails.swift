import SwiftUI

struct EvaluationDetails: View {
    let session: SavedSession
    @Bindable var vm: EvaluateViewModel
    let saving: EvaluationSaving?
    var chartHeight: CGFloat = 120
    @Environment(\.environmentGoals) private var environmentGoals

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if let message = vm.state.status.errorMessage {
                EvaluationFailure(message: message)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if vm.state.showsResults {
                results
            } else {
                introduction
                    .padding(.horizontal, 24)
                setup
            }
            if let saving {
                EvaluationSavePanel(saving: saving)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if !vm.state.episodeRewards.isEmpty {
                EvaluationEpisodeList(episodes: vm.state.episodes, best: vm.state.bestEpisode)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if vm.state.showsResults, vm.state.status != .running {
                VStack(alignment: .leading, spacing: 14) {
                    SettingsHeading(title: "Next evaluation")
                        .padding(.horizontal, 24)
                    setup
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var results: some View {
        EvaluationRewardPanel(
            state: vm.state, algorithm: session.algorithmType,
            trainingReward: session.results.meanReward,
            goal: environmentGoals[session.environmentID], chartHeight: chartHeight)
        FactGrid {
            FactView("Best", vm.state.episodeRewards.max()?.rewardText ?? "—")
            FactView("Lowest", vm.state.episodeRewards.min()?.rewardText ?? "—")
            FactView("Spread", vm.state.stdReward.map { "± \($0.rewardText)" } ?? "—")
            FactView("In training", session.results.meanReward?.rewardText ?? "—")
            FactView("Episode length", vm.state.meanLength, digits: 0)
        }
        .padding(.horizontal, 24)
    }

    private var introduction: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("See how the agent plays")
                    .font(.app(.title3).bold())
                    .foregroundStyle(AppColor.ink)
                Text("It uses what it has learned so far, and learns nothing new while you watch.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            AlgorithmChip(text: session.algorithmType.rawValue)
        }
    }

    private var setup: some View {
        EvaluationSetup(
            episodes: $vm.state.totalEpisodes, rendersLive: $vm.state.renderEnabled,
            speed: $vm.state.renderFPS
        )
        .disabled(vm.state.status == .loading)
        .padding(.horizontal, AppLayout.spacing)
    }
}

private struct EvaluationFailure: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("The evaluation didn't work", systemImage: "exclamationmark.triangle.fill")
                .font(.app(.headline))
                .foregroundStyle(AppColor.declining)
            Text(message)
                .font(.app(.subheadline))
                .foregroundStyle(AppColor.secondaryInk)
                .textSelection(.enabled)
        }
        .surfacePanel(padding: 18)
        .accessibilityElement(children: .combine)
    }
}
