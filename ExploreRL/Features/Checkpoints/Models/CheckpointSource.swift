import Foundation

/// The run or saved agent that a list of checkpoints belongs to.
struct CheckpointSource {
    let environmentID: String
    let state: TrainingState
    let goal: Double?
    let checkpoints: [RunCheckpoint]
    let continueTitle: String
    /// What to tell the person before continuing, if it changes the run they have open.
    var continueMessage: String?
    var notice: String?
    let canContinue: (RunCheckpoint) -> Bool
    let onContinue: (RunCheckpoint) async throws -> Void
    let onSave: (RunCheckpoint, String) async throws -> Void

    var summary: String {
        guard let best = checkpoints.best else {
            return checkpoints.isEmpty ? "None saved yet" : "\(checkpoints.count) saved"
        }
        return "\(checkpoints.count) saved, best at \(best.step.formatted()) steps"
    }
}
