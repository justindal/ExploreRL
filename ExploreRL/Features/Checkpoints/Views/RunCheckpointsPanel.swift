import SwiftUI

/// The checkpoints of the run on the Train page.
struct RunCheckpointsPanel: View {
    let id: String
    let goal: Double?
    @Bindable var vm: TrainViewModel

    var body: some View {
        CheckpointsPanel(
            source: CheckpointSource(
                environmentID: id, state: state, goal: goal, checkpoints: checkpoints,
                continueTitle: "Go Back Here", continueMessage: message,
                notice: vm.checkpointNotices[id],
                canContinue: { $0.step < state.currentTimestep && vm.canGoBack(id) },
                onContinue: { try await vm.goBack(to: $0.step, for: id) },
                onSave: { try await vm.saveCheckpoint($0, for: id, name: $1) }))
    }

    private var message: String {
        let pauses = state.status == .training ? "Training pauses. " : ""
        let refills =
            vm.trainingConfig(for: id).algorithm.usesReplayData
            ? " The agent plays for a while to collect new data before it learns again." : ""
        return "\(pauses)The run so far stays in your Library.\(refills)"
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var checkpoints: [RunCheckpoint] { vm.runCheckpoints[id] ?? [] }
}
