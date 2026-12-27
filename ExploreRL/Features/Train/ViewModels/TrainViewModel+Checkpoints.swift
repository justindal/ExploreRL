import Foundation
import Gymnazo

extension TrainViewModel {
    /// Starts collecting checkpoints of a new run. A run that continues keeps the ones it has.
    func beginCheckpoints(for id: String) {
        if trainingState(for: id).currentTimestep == 0 { setCheckpoints(nil, for: id) }
        if checkpointStores[id] == nil {
            setCheckpoints(storage.makeRunCheckpoints(), for: id)
        }
        syncCheckpointPlan(for: id)
    }

    func restoreCheckpoints(of session: SavedSession) {
        let checkpoints = storage.makeRunCheckpoints()
        checkpoints.replace(
            with: RunCheckpoints(savedIn: storage.folder(for: session.id)),
            through: session.results.currentTimestep)
        setCheckpoints(checkpoints, for: session.environmentID)
    }

    func setCheckpoints(_ checkpoints: RunCheckpoints?, for id: String) {
        checkpointStores[id] = checkpoints
        runCheckpoints[id] = checkpoints?.list
    }

    func changeCheckpoints(for id: String, _ change: (inout CheckpointSettings) -> Void) {
        guard canChangeLiveView(for: id) else { return }
        var config = trainingConfig(for: id)
        change(&config.checkpoints)
        guard config != trainingConfig(for: id) else { return }
        trainingConfigs[id] = config
        syncCheckpointPlan(for: id)
    }

    func syncCheckpointPlan(for id: String) {
        let config = trainingConfig(for: id)
        flushAccumulator(for: id)
        checkpointStores[id]?.follow(
            RunCheckpoints.Plan(config.checkpoints, totalTimesteps: config.totalTimesteps),
            from: trainingState(for: id).currentTimestep)
    }

    func checkpointCallback(for id: String) -> sending [any Callback] {
        guard let checkpoints = checkpointStores[id], let accumulator = accumulators[id] else {
            return []
        }
        return [
            CheckpointCallback(
                checkpoints: checkpoints, previousSeconds: activeTrainingElapsed(for: id),
                episodes: { accumulator.episodes },
                onSave: { [weak self] result in
                    Task { @MainActor in self?.finishCheckpoint(result, in: checkpoints, for: id) }
                })
        ]
    }

    private func finishCheckpoint(
        _ result: Result<Void, any Error>, in checkpoints: RunCheckpoints, for id: String
    ) {
        guard checkpointStores[id] === checkpoints else { return }
        runCheckpoints[id] = checkpoints.list
        checkpointNotices[id] =
            if case .failure(let error) = result {
                storage.isFull(after: error)
                    ? "Storage is full, so new checkpoints aren't being kept."
                    : "The last checkpoint couldn't be kept."
            } else {
                nil
            }
    }
}

extension TrainViewModel {
    func showsCheckpoints(for id: String) -> Bool {
        trainingConfig(for: id).checkpoints.isOn || runCheckpoints[id]?.isEmpty == false
    }

    func canGoBack(_ id: String) -> Bool {
        isTrainingActive && hasAlgorithm(for: id) && openingSessions[id] == nil
            && !snapshottingEnvs.contains(id) && !isResetting(id: id)
    }

    /// Takes the run back to `step`, ready to train on from there.
    ///
    /// The run as it was stays in the Library, and the training that follows belongs to a new run.
    func goBack(to step: Int, for id: String) async throws {
        await pauseTraining(for: id)
        guard canSnapshot(id), let env = env(for: id), let checkpoints = checkpointStores[id] else {
            throw TrainError.invalidConfiguration("Wait for training to stop before going back.")
        }
        guard let checkpoint = checkpoints.list.first(where: { $0.step == step }) else {
            throw TrainError.invalidConfiguration("This checkpoint is no longer available.")
        }
        snapshottingEnvs.insert(id)
        defer { snapshottingEnvs.remove(id) }
        try await keepWholeRun(for: id)

        let config = trainingConfig(for: id)
        try await TrainingDevice.prepare {
            try await self.restoreAgent(
                for: id, env: env, config: config, from: checkpoint.checkpoint)
        }
        rewind(id, to: checkpoint, of: checkpoints)
    }

    /// Saves the run before a part of it is left behind.
    private func keepWholeRun(for id: String) async throws {
        saveRun(for: id)
        await runSaves[id]?.value
        guard recentRuns[id] == nil || autoSaveNotices[id] == nil else {
            throw TrainError.invalidConfiguration(
                "The run so far couldn't be saved, so going back would lose it. Free up some space and try again."
            )
        }
    }

    private func rewind(_ id: String, to checkpoint: RunCheckpoint, of checkpoints: RunCheckpoints) {
        flushAccumulator(for: id)
        accumulators[id] = nil
        updateTrainingState(for: id) {
            $0 = $0.rewound(to: checkpoint)
            $0.status =
                checkpoint.step >= trainingConfig(for: id).totalTimesteps ? .completed : .paused
            $0.statusMessage = nil
        }
        let startStep = min(trainingTimings[id]?.initialTimestep ?? 0, checkpoint.step)
        trainingTimings[id] = TrainingTiming(
            startedAt: .now, initialTimestep: startStep,
            previousElapsed: checkpoint.details.trainingSeconds)
        trainingTimings[id]?.pause(at: .now)

        if let versions = learningVersions[id] {
            let earlier = storage.makeLearningVersions()
            earlier.replace(with: versions, before: checkpoint.step)
            learningVersions[id] = earlier
        }
        let earlier = storage.makeRunCheckpoints()
        earlier.replace(with: checkpoints, through: checkpoint.step)
        setCheckpoints(earlier, for: id)

        recentRuns[id] = nil
        refills[id] =
            trainingConfig(for: id).algorithm.usesReplayData ? ReplayRefill() : nil
    }

    func saveCheckpoint(_ checkpoint: RunCheckpoint, for id: String, name: String) async throws {
        flushAccumulator(for: id)
        let state = trainingState(for: id)
        _ = try storage.saveCheckpoint(
            checkpoint, of: makeSession(for: id, state: state), history: state.history,
            versions: learningVersions[id], checkpoints: checkpointStores[id], name: name)
        await refreshSavedAgents()
        savedRunCount += 1
    }
}
