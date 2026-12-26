extension TrainViewModel {
    /// The current run, until it has trained all its steps.
    var unfinishedRunID: String? {
        currentRunID.flatMap { isFinished($0) ? nil : $0 }
    }

    func isFinished(_ id: String) -> Bool { trainingState(for: id).status == .completed }

    func runProgress(for id: String) -> Double? {
        guard !isFinished(id) else { return nil }
        return min(
            1, trainingState(for: id).progress(totalTimesteps: trainingConfig(for: id).totalTimesteps))
    }

    func otherRunID(whileViewing id: String) -> String? {
        guard let unfinishedRunID, unfinishedRunID != id, trainingState(for: id).status == .idle else {
            return nil
        }
        return unfinishedRunID
    }

    func menuAvailability(for id: String) -> TrainingMenuAvailability {
        let state = trainingState(for: id)
        let hasStarted = state.currentTimestep > 0
        let canSnapshot = canSnapshot(id)
        return TrainingMenuAvailability(
            canEvaluate: hasStarted && canSnapshot,
            canSave: canSnapshot,
            canLoad: state.status != .training,
            canReset: hasStarted && !isResetting(id: id),
            canChangeLiveView: canChangeLiveView(for: id)
        )
    }
}
