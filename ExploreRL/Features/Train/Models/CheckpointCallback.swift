import Foundation
import Gymnazo
import os

/// Keeps checkpoints of the run at even steps, and one whenever its average reward peaks.
nonisolated final class CheckpointCallback: Callback {
    private static let log = Logger(subsystem: "ExploreRL", category: "Checkpoints")

    private let checkpoints: RunCheckpoints
    private let previousSeconds: TimeInterval
    private let episodes: @Sendable () -> EpisodeTally
    private let onSave: @Sendable (Result<Void, any Error>) -> Void
    private let start = ContinuousClock.now
    private var agent: TrainingAgent?

    init(
        checkpoints: RunCheckpoints, previousSeconds: TimeInterval,
        episodes: @escaping @Sendable () -> EpisodeTally,
        onSave: @escaping @Sendable (Result<Void, any Error>) -> Void
    ) {
        self.checkpoints = checkpoints
        self.previousSeconds = previousSeconds
        self.episodes = episodes
        self.onSave = onSave
    }

    func onAttach(to agent: TrainingAgent) {
        self.agent = agent
    }

    func onStep(locals: CallbackLocals) -> Bool {
        let step = locals.numTimesteps
        guard let agent, let occasion = checkpoints.occasion(at: step, score: { episodes().score })
        else { return true }
        let episodes = episodes()
        let details = RunCheckpoint.Details(
            episodeCount: episodes.count, averageReward: episodes.averageReward,
            trainingSeconds: previousSeconds + (ContinuousClock.now - start) / .seconds(1),
            isScheduled: occasion == .scheduled)
        let result = Result { try checkpoints.save(at: step, details: details, save: agent.save) }
        if case .failure(let error) = result {
            Self.log.error(
                "Keeping a checkpoint failed: \(String(reflecting: error), privacy: .public)")
        }
        onSave(result)
        return true
    }
}
