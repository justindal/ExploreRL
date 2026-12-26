import SwiftUI

struct CurrentRunHeader: View {
    let id: String
    let title: String
    @Bindable var vm: TrainViewModel
    let open: () -> Void
    @AppStorage(AppPreferenceKeys.showsChartWhenFolded) private var showsChartWhenFolded = false

    var body: some View {
        let live = LiveRunStage(id: id, vm: vm)
        let preview = RunPreview(
            isRendering: vm.trainingConfig(for: id).renderDuringTraining, isActive: live != nil,
            showsEnvironment: live?.showsEnvironment == true,
            showsChartWhenFolded: showsChartWhenFolded)
        StageHeader(poster: poster, isFolded: preview.isFolded) {
            RunPicture(live: live, poster: poster, open: open)
        } details: {
            VStack(alignment: .leading, spacing: 8) {
                Button(action: open) { summary }
                    .buttonStyle(.plain)
                    .stageTitle()
                RunStatusRow(
                    text: vm.runHeadline(for: id), isLive: state.status == .training,
                    control: preview.control, poster: poster)
                ProgressView(value: min(1, progress))
                    .tint(poster.ink)
                    .padding(.top, 6)
                    .accessibilityLabel("Training progress")
            }
        }
    }

    private var summary: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                if vm.isSolved(id) { SolvedMark().font(.app(.title3)) }
            }
            Spacer(minLength: 0)
            if let reward = state.meanReward {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(reward.formatted(.number.precision(.fractionLength(1))))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("avg")
                        .font(.app(.subheadline).weight(.medium))
                        .opacity(0.85)
                }
                .fixedSize()
                .accessibilityElement()
                .accessibilityLabel("Average reward \(reward.rewardText)")
            }
        }
        .font(.app(.title).bold())
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens this training run")
    }

    private var progress: Double {
        state.progress(totalTimesteps: vm.trainingConfig(for: id).totalTimesteps)
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
