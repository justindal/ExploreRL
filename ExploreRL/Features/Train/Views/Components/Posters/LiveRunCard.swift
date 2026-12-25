import SwiftUI

struct LiveRunCard: View {
    let id: String
    let title: String
    @Bindable var vm: TrainViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if stage != nil, !dynamicTypeSize.isAccessibilitySize {
                card(isWide: true)
                    .frame(minWidth: 1_000)
            }
            card(isWide: false)
        }
        .clipShape(.rect(cornerRadius: 30, style: .continuous))
        .contentShape(.rect(cornerRadius: 30, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func card(isWide: Bool) -> some View {
        backdrop
            .frame(maxWidth: .infinity)
            .frame(height: stage == nil || isWide ? 274 : 340)
            .overlay { liveStage(isWide: isWide) }
            .overlay(alignment: .top) { header }
            .overlay(alignment: .bottom) { progressBar }
    }

    @ViewBuilder
    private var backdrop: some View {
        if stage == nil {
            EnvironmentPosterArt(poster: poster)
        } else {
            poster.background
        }
    }

    @ViewBuilder
    private func liveStage(isWide: Bool) -> some View {
        if let stage {
            stage
                .frame(maxWidth: isWide ? 420 : .infinity)
                .padding(.horizontal, 20)
                .padding(.top, isWide ? 20 : 84)
                .padding(.bottom, 62)
        }
    }

    private var stage: LiveRunStage? { LiveRunStage(id: id, vm: vm) }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.app(.title2).bold())
                Text(status)
                    .font(.app(.subheadline).weight(.medium))
                    .opacity(0.85)
            }
            Spacer(minLength: 12)
            if let reward = state.meanReward {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(reward.formatted(.number.precision(.fractionLength(1))))
                        .font(.app(.title2).bold())
                        .contentTransition(.numericText())
                    Text("avg reward")
                        .font(.app(.subheadline))
                        .opacity(0.7)
                }
            }
        }
        .monospacedDigit()
        .foregroundStyle(poster.ink)
        .padding(20)
    }

    private var progressBar: some View {
        ProgressView(value: min(1, state.progress(totalTimesteps: vm.trainingConfig(for: id).totalTimesteps)))
            .tint(poster.ink)
            .padding(20)
            .padding(.trailing, stage?.showsEnvironment == true ? 104 : 0)
            .accessibilityLabel("Training progress")
    }

    private var status: String {
        state.status == .training && !vm.isSettingUp(id)
            ? "Learning now, \(vm.runHeadline(for: id))" : vm.runHeadline(for: id)
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
