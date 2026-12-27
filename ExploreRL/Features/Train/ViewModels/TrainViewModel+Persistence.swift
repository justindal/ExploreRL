//
//  TrainViewModel+Persistence.swift
//  ExploreRL
//

import Foundation
import Gymnazo

extension TrainViewModel {

    func saveSession(for id: String, name: String) async throws {
        let snapshot = try await makeSnapshot(for: id)
        defer { storage.discard(snapshot) }
        _ = try keep(snapshot, name: name)
        await refreshSavedAgents()
    }

    func canSnapshot(_ id: String) -> Bool {
        trainingTasks[id] == nil && !snapshottingEnvs.contains(id) && !resettingEnvs.contains(id)
            && trainingState(for: id).status != .training && trainingState(for: id).currentTimestep > 0
            && hasAlgorithm(for: id) && refills[id]?.isCollecting != true
    }

    func hasAlgorithm(for id: String) -> Bool {
        switch trainingConfig(for: id).algorithm {
        case .qLearning, .sarsa: tabularAgents[id] != nil
        case .dqn: dqnAlgorithms[id] != nil
        case .ppo: ppoAlgorithms[id] != nil
        case .sac: sacAlgorithms[id] != nil
        case .td3: td3Algorithms[id] != nil
        }
    }

    func makeSnapshot(for id: String) async throws -> TrainingSnapshot {
        guard canSnapshot(id), isTrainingActive else {
            throw TrainError.invalidConfiguration("Wait for training to stop before creating a checkpoint.")
        }
        snapshottingEnvs.insert(id)
        defer { snapshottingEnvs.remove(id) }
        flushAccumulator(for: id)
        let state = trainingState(for: id)
        let session = makeSession(for: id, state: state)
        let snapshot = TrainingSnapshot(
            session: session, history: state.history,
            directory: storage.snapshotDirectory(for: session.id),
            versions: learningVersions[id], checkpoints: checkpointStores[id])
        do {
            try await checkpointWriter(for: id)?(snapshot.checkpointDirectory)
            try Task.checkCancellation()
            return snapshot
        } catch {
            storage.discard(snapshot)
            throw error
        }
    }

    func makeSession(
        for id: String, state: TrainingState, sessionID: UUID = UUID(), name: String = "Current run",
        startedAt: Date = .now
    ) -> SavedSession {
        let config = trainingConfig(for: id)
        return SavedSession(
            id: sessionID, name: name, environmentID: id, algorithmType: config.algorithm,
            trainingConfig: config, results: state.results, envSettings: settings(for: id),
            savedAt: startedAt, modifiedAt: .now,
            environmentVersion: EnvironmentVersion.current(for: id),
            observationVersion: id == MetroRunnerSettings.id ? MetroRunnerObservation.version : nil,
            activeTrainingSeconds: activeTrainingElapsed(for: id),
            timingStartTimestep: trainingTimings[id]?.initialTimestep,
            learningResumesAt: learningResumeStep(for: id),
            appVersion: AppRelease.version, gymnazoVersion: GymnazoRelease.version,
            parentID: parentSessionIDs[id],
            parentRevision: parentSessionIDs[id] == nil ? nil : parentRevisions[id]
        )
    }

    typealias CheckpointWriter = @MainActor @Sendable (URL) async throws -> Void

    /// A function that saves the agent `id` has now, even if another one replaces it later.
    func checkpointWriter(for id: String) -> CheckpointWriter? {
        switch trainingConfig(for: id).algorithm {
        case .qLearning, .sarsa:
            guard let agent = tabularAgents[id] else { return nil }
            return { try await agent.save(to: $0) }
        case .dqn:
            guard let agent = dqnAlgorithms[id] else { return nil }
            return { try await agent.save(to: $0) }
        case .ppo:
            guard let agent = ppoAlgorithms[id] else { return nil }
            return { try await agent.save(to: $0) }
        case .sac:
            guard let agent = sacAlgorithms[id] else { return nil }
            return { try await agent.save(to: $0) }
        case .td3:
            guard let agent = td3Algorithms[id] else { return nil }
            return { try await agent.save(to: $0) }
        }
    }

    @MainActor
    @discardableResult
    func openSession(_ session: SavedSession, at step: Int? = nil) -> Task<Void, Never>? {
        let id = session.environmentID
        guard openingSessions[id] == nil else { return nil }
        let isOpen = recentRuns[id]?.id == session.id && hasAlgorithm(for: id)
        if isOpen, step == nil { return nil }
        openingSessions[id] = session
        sessionErrors[id] = nil
        return Task {
            do {
                if !isOpen { try await loadSession(session) }
                if let step { try await goBack(to: step, for: id) }
            } catch {
                sessionErrors[id] = error.localizedDescription
            }
            openingSessions[id] = nil
            await loadEnv(id: id)
        }
    }

    @MainActor
    func loadSession(_ session: SavedSession) async throws {
        try SessionCompatibility.validate(session)
        let id = session.environmentID

        guard !snapshottingEnvs.contains(id), !resettingEnvs.contains(id) else {
            throw TrainError.invalidConfiguration("Wait for the current session operation to finish.")
        }
        snapshottingEnvs.insert(id)
        defer { snapshottingEnvs.remove(id) }
        let task = trainingTasks[id]
        task?.cancel()
        await task?.value
        await runSaves[id]?.value
        let session = storage.agent(withID: session.id) ?? session
        stopFlushLoop(for: id)
        accumulators[id] = nil
        trainingTimings[id] = nil
        trainingPhases[id] = nil
        trainingTasks[id] = nil
        parentSessionIDs[id] = nil
        recentRuns[id] = nil
        learningVersions[id] = nil
        setCheckpoints(nil, for: id)
        checkpointNotices[id] = nil
        refills[id] = nil
        autoSaveNotices[id] = nil
        tabularAgents[id] = nil
        dqnAlgorithms[id] = nil
        ppoAlgorithms[id] = nil
        sacAlgorithms[id] = nil
        td3Algorithms[id] = nil
        renderSnapshots[id] = nil

        envSettings[id] = session.envSettings
        trainingConfigs[id] = session.trainingConfig

        do {
            try await restoreAlgorithm(from: session)
        } catch {
            throw SessionCompatibility.explain(error, loading: session)
        }

        let history = try? await storage.loadHistory(for: session.id)
        var restoredState = TrainingState(
            results: session.results, history: history ?? TrainingHistory())
        restoredState.status =
            restoredState.hasFinished(totalTimesteps: session.trainingConfig.totalTimesteps)
            ? .completed : .paused
        trainingTimings[id] = TrainingTiming(
            startedAt: .now,
            initialTimestep: session.timingStartTimestep ?? restoredState.currentTimestep,
            previousElapsed: session.activeTrainingSeconds ?? 0
        )
        trainingTimings[id]?.pause(at: .now)
        trainingStates[id] = restoredState
        adopt(session)
    }

    private func restoreAlgorithm(from session: SavedSession) async throws {
        let id = session.environmentID
        await createEnv(id: id)
        if case .error(let error) = envStates[id] { throw error }
        let checkpointDir = storage.checkpointDirectory(for: session.id)

        switch session.algorithmType {
        case .qLearning, .sarsa:
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            tabularAgents[id] = try TabularAgent.load(from: checkpointDir, env: algorithmEnv)
        case .dqn:
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            dqnAlgorithms[id] = try await DQN.load(from: checkpointDir, env: algorithmEnv)
        case .ppo:
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            ppoAlgorithms[id] = try await PPO.load(from: checkpointDir, env: algorithmEnv)
        case .sac:
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            sacAlgorithms[id] = try await SAC.load(from: checkpointDir, env: algorithmEnv)
        case .td3:
            let algorithmEnv = try await makeAlgorithmEnv(for: id)
            td3Algorithms[id] = try await TD3.load(from: checkpointDir, env: algorithmEnv)
        }
    }
}
