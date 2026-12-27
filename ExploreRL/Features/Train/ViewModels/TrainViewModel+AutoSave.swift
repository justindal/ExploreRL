import Foundation
import Gymnazo
import os

extension TrainViewModel {
    private static let log = Logger(subsystem: "ExploreRL", category: "AutoSave")

    func beginRecentRun(for id: String) {
        guard autoSaveTiming != nil else { return }
        let state = trainingState(for: id)
        if state.currentTimestep == 0 { recentRuns[id] = nil }
        guard recentRuns[id] == nil else { return }
        recentRuns[id] = RecentRun(
            firstEpisode: state.episodeCount, previousElapsed: activeTrainingElapsed(for: id))
    }

    /// Continues the entry of a recent run, or starts a new run from a saved agent.
    func adopt(_ session: SavedSession) {
        let id = session.environmentID
        let hasReplayData = storage.folder(for: session.id).replayData.fileExists
        if session.origin == .autosaved {
            parentSessionIDs[id] = session.parentID
            parentRevisions[id] = session.parentRevision
            if autoSaveTiming != nil {
                recentRuns[id] = RecentRun(
                    resuming: session,
                    hasReplayData: hasReplayData || !session.algorithmType.usesReplayData)
            }
        } else {
            parentSessionIDs[id] = session.id
            parentRevisions[id] = session.trainingRevision
        }
        restoreLearningVersions(of: session)
        restoreCheckpoints(of: session)
        prepareRefill(for: session, hasReplayData: hasReplayData)
    }

    func agentCallbacks(for id: String) -> sending [any Callback] {
        if let refill = refills[id], refill.isCollecting, let step = refill.learningResumesAt {
            return [StepLimitCallback(limit: step)]
        }
        let callbacks = versionCallback(for: id) + checkpointCallback(for: id)
            + earlyStopCallback(for: id)
        guard let timing = autoSaveTiming, let run = recentRuns[id] else { return callbacks }
        let trained = Duration.seconds(activeTrainingElapsed(for: id) - run.previousElapsed)
        return callbacks + [
            AutoSaveCallback(
                firstSave: run.savedStep == nil
                    ? max(.zero, timing.firstSave - trained) : timing.interval,
                interval: timing.interval,
                hasFinishedEpisode: run.hasFinishedEpisode(in: trainingState(for: id)),
                makeDirectory: { [storage] in try storage.makeStagingDirectory() },
                onSave: { [weak self] result in
                    Task { @MainActor in self?.finishLightSave(result, for: id, loadID: run.loadID) }
                })
        ]
    }

    /// Saves everything the run needs to continue, once training has stopped.
    ///
    /// The checkpoint is written before the run can train again. Filing it happens afterwards.
    func saveRun(for id: String) {
        guard autoSaveTiming != nil, refills[id]?.isCollecting != true,
            let run = recentRuns[id], let writer = checkpointWriter(for: id)
        else { return }
        flushAccumulator(for: id)
        let state = trainingState(for: id)
        guard state.currentTimestep > 0, run.needsFullSave(of: state) else { return }
        let session = makeRunSession(for: id, run: run, state: state)
        let write = Task {
            let directory = try storage.makeStagingDirectory()
            do {
                let save = AutoSaveCheckpoint(directory: directory, timestep: state.currentTimestep)
                try await TrainingDevice.prepare { try await writer(save.checkpoint) }
                return save.directory
            } catch {
                try? FileManager.default.removeItem(at: directory)
                throw error
            }
        }
        checkpointWrites[id] = write
        recentRuns[id]?.savedStep = state.currentTimestep
        recentRuns[id]?.savedReplayData = true
        file(session, history: state.history, checkpoint: write)
    }

    func finishSaving() async {
        for task in trainingTasks.values { await task.value }
        for task in runSaves.values { await task.value }
    }

    private func finishLightSave(
        _ result: Result<AutoSaveCheckpoint, any Error>, for id: String, loadID: UUID
    ) {
        switch result {
        case .failure(let error):
            reportFailedSave(error, for: id)
        case .success(let save):
            guard let run = recentRuns[id], run.loadID == loadID, save.timestep > run.savedStep ?? 0
            else {
                try? FileManager.default.removeItem(at: save.directory)
                return
            }
            flushAccumulator(for: id)
            let state = trainingState(for: id).rewound(to: save.timestep)
            recentRuns[id]?.savedStep = save.timestep
            recentRuns[id]?.savedReplayData = !trainingConfig(for: id).algorithm.usesReplayData
            file(
                makeRunSession(for: id, run: run, state: state), history: state.history,
                checkpoint: Task { save.directory })
        }
    }

    private func makeRunSession(
        for id: String, run: RecentRun, state: TrainingState
    ) -> SavedSession {
        var state = state
        if state.status == .training {
            state.status = .paused
            state.statusMessage = nil
        }
        return makeSession(
            for: id, state: state, sessionID: run.id, name: runName(for: id),
            startedAt: run.startedAt)
    }

    private func file(
        _ session: SavedSession, history: TrainingHistory, checkpoint: Task<URL, any Error>
    ) {
        let id = session.environmentID
        let versions = learningVersions[id]
        let checkpoints = checkpointStores[id]
        let previous = runSaves[id]
        let saveID = UUID()
        pendingSaves.insert(saveID)
        runSaves[id] = Task {
            defer { pendingSaves.remove(saveID) }
            await previous?.value
            do {
                let directory = try await checkpoint.value
                defer { try? FileManager.default.removeItem(at: directory) }
                try await file(
                    session, history: history, versions: versions, checkpoints: checkpoints,
                    from: directory)
                autoSaveNotices[id] = nil
                savedRunCount += 1
            } catch {
                if recentRuns[id]?.id == session.id { recentRuns[id]?.savedStep = nil }
                reportFailedSave(error, for: id)
            }
        }
    }

    private func file(
        _ session: SavedSession, history: TrainingHistory, versions: LearningVersions?,
        checkpoints: RunCheckpoints?, from directory: URL
    ) async throws {
        let checkpoint = directory.appending(path: "checkpoint", directoryHint: .isDirectory)
        let activeRuns = Set(recentRuns.values.map(\.id) + openingSessions.values.map(\.id))
        do {
            try await storage.saveRun(
                session, history: history, checkpoint: checkpoint, versions: versions,
                checkpoints: checkpoints, protecting: activeRuns)
        } catch RecentRunError.alreadyKept {
            guard let branch = branchFromKeptRun(session) else { return }
            try await storage.saveRun(
                branch, history: history, checkpoint: checkpoint, versions: versions,
                checkpoints: checkpoints, protecting: activeRuns)
        }
    }

    /// Moves a run that was kept in the Library to an entry of its own.
    private func branchFromKeptRun(_ session: SavedSession) -> SavedSession? {
        guard let kept = storage.agent(withID: session.id) else { return nil }
        detachIfKept(session.environmentID)
        guard session.results.currentTimestep > kept.results.currentTimestep else { return nil }
        var branch = session
        branch.id = recentRuns[session.environmentID]?.id ?? UUID()
        branch.parentID = kept.id
        branch.parentRevision = kept.trainingRevision
        return branch
    }

    func detachIfKept(_ id: String) {
        guard let run = recentRuns[id], let kept = storage.agent(withID: run.id),
            kept.origin != .autosaved
        else { return }
        didKeep(kept, for: id)
        recentRuns[id] = run.branch(from: kept)
    }

    private func didKeep(_ agent: SavedSession, for id: String) {
        parentSessionIDs[id] = agent.id
        parentRevisions[id] = agent.trainingRevision
        recentRuns[id] = nil
        autoSaveNotices[id] = nil
    }

    private func reportFailedSave(_ error: any Error, for id: String) {
        Self.log.error("Saving a run failed: \(String(reflecting: error), privacy: .public)")
        autoSaveNotices[id] =
            storage.isFull(after: error)
            ? "Storage is full, so this run isn't being saved."
            : "This run couldn't be saved automatically."
    }
}

extension TrainViewModel {
    /// The saved agent this run continued from, if it can take over the run's progress.
    func updatableAgent(for id: String) -> SavedSession? {
        detachIfKept(id)
        guard let parentID = parentSessionIDs[id], let parent = storage.agent(withID: parentID),
            parent.origin != .autosaved
        else { return nil }
        return parent
    }

    /// Turns the run into a saved agent. Training that follows belongs to a new run.
    func keep(_ snapshot: TrainingSnapshot, name: String) throws -> SavedSession {
        let id = snapshot.session.environmentID
        detachIfKept(id)
        var snapshot = snapshot
        snapshot.session.parentID = parentSessionIDs[id]
        snapshot.session.parentRevision = parentSessionIDs[id] == nil ? nil : parentRevisions[id]
        let agent = try storage.saveSnapshot(
            snapshot, name: name, id: recentRuns[id]?.id ?? UUID())
        didKeep(agent, for: id)
        return agent
    }

    func updateAgent(_ agentID: UUID, from id: String) async throws {
        let snapshot = try await makeSnapshot(for: id)
        defer { storage.discard(snapshot) }
        let run = recentRuns[id]
        await runSaves[id]?.value
        var session = snapshot.session
        session.id = run?.id ?? session.id
        let agent = try storage.updateAgent(
            agentID, with: session, history: snapshot.history,
            checkpoint: snapshot.checkpointDirectory, versions: snapshot.versions,
            checkpoints: snapshot.checkpoints)
        storage.invalidateExportCache()
        if let run { try? storage.delete(sessionID: run.id) }
        didKeep(agent, for: id)
        await refreshSavedAgents()
    }
}
