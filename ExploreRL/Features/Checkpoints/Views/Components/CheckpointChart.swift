import SwiftUI

/// The reward curve of the run, where touching it picks the nearest checkpoint.
struct CheckpointChart: View {
    let state: TrainingState
    let goal: Double?
    let checkpoints: [RunCheckpoint]
    let selected: RunCheckpoint?
    let onSelect: (RunCheckpoint) -> Void

    var body: some View {
        let curve = RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory)
        if !curve.average.isEmpty {
            RewardCurveChart(
                curve: curve, goal: goal.flatMap { curve.isWithinReach($0) ? $0 : nil },
                isGrowing: state.status == .training, checkpoints: checkpoints.map(\.step),
                selectedStep: selection
            )
            .frame(height: 180)
        }
    }

    private var selection: Binding<Int?> {
        Binding(
            get: { selected?.step },
            set: { step in
                guard let step, let checkpoint = checkpoints.nearest(to: step) else { return }
                onSelect(checkpoint)
            })
    }
}
