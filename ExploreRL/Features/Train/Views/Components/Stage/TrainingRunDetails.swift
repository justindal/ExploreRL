import Gymnazo
import SwiftUI

struct TrainingRunDetails: View {
    let id: String
    let env: any Env
    @Bindable var vm: TrainViewModel
    var showsCharts = true
    let onEditSettings: () -> Void
    let onEvaluate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if vm.isFinished(id) {
                FinishedRunActions(id: id, vm: vm, onEvaluate: onEvaluate)
                    .padding(.horizontal, AppLayout.spacing)
            }
            if state.hasHistory {
                if showsCharts {
                    TrainingRewardPanel(
                        state: state, algorithm: config.algorithm, goal: env.spec?.rewardThreshold,
                        checkpoints: vm.runCheckpoints[id] ?? [])
                }
                TrainingFactsView(id: id, vm: vm)
                    .padding(.horizontal, 24)
                if vm.showsCheckpoints(for: id) {
                    RunCheckpointsPanel(id: id, goal: env.spec?.rewardThreshold, vm: vm)
                        .padding(.horizontal, AppLayout.spacing)
                }
            } else {
                introduction
                    .padding(.horizontal, 24)
                if vm.otherRunID(whileViewing: id) != nil {
                    StartTrainingButton(id: id, vm: vm)
                        .padding(.horizontal, 24)
                }
            }
            if let agent = vm.solvedAgents[id] {
                SolvedAgentPanel(agent: agent)
                    .padding(.horizontal, AppLayout.spacing)
            }
            RunSettingsSummary(
                config: config, goal: env.spec?.rewardThreshold, onEdit: onEditSettings)
                .padding(.horizontal, 24)
            if showsCharts, state.hasHistory {
                TrainingChartsSection(state: state)
                    .padding(.horizontal, 24)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(env.spec?.description ?? "Train an agent in this environment.")
                    .font(.app(.title3).weight(.semibold))
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 12)
                AlgorithmChip(text: config.algorithm.rawValue)
            }
            if let goal = env.spec?.rewardThreshold {
                Text(
                    "Solved when it averages \(goal.formatted()) over \(SolvedRule.episodes) episodes"
                )
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var config: TrainingConfig { vm.trainingConfig(for: id) }
}
