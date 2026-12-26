import Foundation
import Gymnazo
import os

extension TrainViewModel {
    func prepareRefill(for session: SavedSession, hasReplayData: Bool) {
        let id = session.environmentID
        let step = session.results.currentTimestep
        guard session.algorithmType.usesReplayData, step > 0 else { return }
        if let resumesAt = session.learningResumesAt, resumesAt > step {
            refills[id] = ReplayRefill(learningResumesAt: resumesAt)
        } else if !hasReplayData {
            refills[id] = ReplayRefill()
        }
    }

    func isRefilling(_ id: String) -> Bool {
        trainingState(for: id).status == .training && refills[id]?.isCollecting == true
    }

    /// Lets the agent play without learning until it has enough replay data again.
    ///
    /// The agent uses its own actions meanwhile, and gets its settings back before this returns.
    func refillReplayData(
        for id: String, config: TrainingConfig, collect: () async throws -> Void
    ) async throws {
        guard let refill = refills[id] else { return }
        let step = trainingState(for: id).currentTimestep
        let steps = refillSteps(for: id, config: config)
        let resumesAt = min(
            refill.learningResumesAt ?? step + steps.wanted, step + steps.limit)
        guard resumesAt > step else {
            if refill.isCollecting { try await rebuildAgent(for: id, config: config) }
            refills[id] = nil
            return
        }
        do {
            try await Task { try await rebuildAgent(for: id, config: config.collectingOnly) }.value
        } catch {
            Logger(subsystem: "ExploreRL", category: "Refill")
                .error("Refilling failed: \(String(reflecting: error), privacy: .public)")
            refills[id] = nil
            return
        }

        refills[id] = ReplayRefill(learningResumesAt: resumesAt, isCollecting: true)
        let result: Result<Void, any Error>
        do {
            try await collect()
            result = .success(())
        } catch {
            result = .failure(error)
        }
        try await Task { try await rebuildAgent(for: id, config: config) }.value
        refills[id]?.isCollecting = false
        flushAccumulator(for: id)
        if trainingState(for: id).currentTimestep >= resumesAt { refills[id] = nil }
        try result.get()
        try Task.checkCancellation()
    }

    func learningResumeStep(for id: String) -> Int? {
        guard let refill = refills[id] else { return nil }
        return refill.learningResumesAt
            ?? trainingState(for: id).currentTimestep
            + refillSteps(for: id, config: trainingConfig(for: id)).wanted
    }

    private func refillSteps(
        for id: String, config: TrainingConfig
    ) -> (wanted: Int, limit: Int) {
        let learningStarts: Int
        var batchSize: Int
        var bufferSize: Int
        (learningStarts, batchSize, bufferSize) =
            switch config.algorithm {
            case .dqn: (config.dqn.learningStarts, config.dqn.batchSize, config.dqn.bufferSize)
            case .sac: (config.sac.learningStarts, config.sac.batchSize, config.sac.bufferSize)
            case .td3: (config.td3.learningStarts, config.td3.batchSize, config.td3.bufferSize)
            case .qLearning, .sarsa, .ppo: (0, 0, 0)
            }
        if let env = env(for: id) {
            clampReplayHyperparameters(for: env, bufferSize: &bufferSize, batchSize: &batchSize)
        }
        let remaining = config.totalTimesteps - trainingState(for: id).currentTimestep
        return (
            ReplayRefill.steps(
                learningStarts: learningStarts, batchSize: batchSize, bufferSize: bufferSize),
            max(batchSize, remaining / 2)
        )
    }

    private func rebuildAgent(for id: String, config: TrainingConfig) async throws {
        guard let env = env(for: id) else { throw TrainError.environmentNotLoaded }
        let directory = try storage.makeStagingDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try await TrainingDevice.prepare {
            try await self.checkpointWriter(for: id)?(directory)
            switch config.algorithm {
            case .dqn:
                _ = try await self.dqnAlgorithm(
                    for: id, env: env, config: config, restoringFrom: directory)
            case .sac:
                _ = try await self.sacAlgorithm(
                    for: id, env: env, config: config, restoringFrom: directory)
            case .td3:
                _ = try await self.td3Algorithm(
                    for: id, env: env, config: config, restoringFrom: directory)
            case .qLearning, .sarsa, .ppo: break
            }
        }
    }
}
