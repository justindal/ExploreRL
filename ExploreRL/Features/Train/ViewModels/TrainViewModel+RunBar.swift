extension TrainViewModel {
    func otherRunID(whileViewing id: String) -> String? {
        guard let currentRunID, currentRunID != id, trainingState(for: id).status == .idle else {
            return nil
        }
        return currentRunID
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
