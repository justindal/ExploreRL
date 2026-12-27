import Foundation

extension SessionStorage {
    /// Saves an earlier point of a run or agent as an agent of its own.
    func saveCheckpoint(
        _ checkpoint: RunCheckpoint, of session: SavedSession, history: TrainingHistory,
        versions: LearningVersions?, checkpoints: RunCheckpoints?, name: String
    ) throws -> SavedSession {
        var state = TrainingState(results: session.results, history: history)
            .rewound(to: checkpoint)
        state.status =
            state.hasFinished(totalTimesteps: session.trainingConfig.totalTimesteps)
            ? .completed : .paused
        state.statusMessage = nil
        var earlier = session
        earlier.results = state.results
        earlier.activeTrainingSeconds = checkpoint.details.trainingSeconds
        earlier.timingStartTimestep = session.timingStartTimestep.map { min($0, checkpoint.step) }
        earlier.learningResumesAt = nil
        earlier.updatedFromRun = nil
        return try saveSnapshot(
            TrainingSnapshot(
                session: earlier, history: state.history, directory: checkpoint.directory,
                versions: versions, checkpoints: checkpoints),
            name: name)
    }

    func saveCheckpoint(
        _ checkpoint: RunCheckpoint, of session: SavedSession, name: String
    ) throws -> SavedSession {
        let folder = folder(for: session.id)
        return try saveCheckpoint(
            checkpoint, of: session, history: history(in: folder),
            versions: LearningVersions(savedIn: folder),
            checkpoints: RunCheckpoints(savedIn: folder), name: name)
    }
}

nonisolated extension TrainingState {
    /// The state at `checkpoint`, also when the charts no longer reach back that far.
    func rewound(to checkpoint: RunCheckpoint) -> TrainingState {
        var state = rewound(to: checkpoint.step)
        state.episodeCount = checkpoint.details.episodeCount
        state.meanReward = checkpoint.details.averageReward
        state.explorationRate = state.explorationRateHistory.last ?? state.explorationRate
        return state
    }
}
