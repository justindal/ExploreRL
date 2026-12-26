import Foundation
import Gymnazo

nonisolated struct AutoSaveCheckpoint: Sendable {
    let directory: URL
    let timestep: Int

    var checkpoint: URL { directory.appending(path: "checkpoint", directoryHint: .isDirectory) }
}

/// Saves the agent's networks between steps, without replay data.
nonisolated final class AutoSaveCallback: Callback {
    private let interval: Duration
    private let hasFinishedEpisode: Bool
    private let makeDirectory: @Sendable () throws -> URL
    private let onSave: @Sendable (Result<AutoSaveCheckpoint, any Error>) -> Void
    private var nextSave: ContinuousClock.Instant
    private var agent: TrainingAgent?

    init(
        firstSave: Duration, interval: Duration, hasFinishedEpisode: Bool,
        makeDirectory: @escaping @Sendable () throws -> URL,
        onSave: @escaping @Sendable (Result<AutoSaveCheckpoint, any Error>) -> Void
    ) {
        self.interval = interval
        self.hasFinishedEpisode = hasFinishedEpisode
        self.makeDirectory = makeDirectory
        self.onSave = onSave
        nextSave = .now + firstSave
    }

    func onAttach(to agent: TrainingAgent) {
        self.agent = agent
    }

    func onStep(locals: CallbackLocals) -> Bool {
        guard let agent, ContinuousClock.now >= nextSave,
            hasFinishedEpisode || locals.numEpisodes > 0
        else { return true }
        onSave(Result { try save(agent, timestep: locals.numTimesteps) })
        nextSave = .now + interval
        return true
    }

    private func save(_ agent: TrainingAgent, timestep: Int) throws -> AutoSaveCheckpoint {
        let save = AutoSaveCheckpoint(directory: try makeDirectory(), timestep: timestep)
        do {
            try agent.save(to: save.checkpoint)
            return save
        } catch {
            try? FileManager.default.removeItem(at: save.directory)
            throw error
        }
    }
}

nonisolated final class StepLimitCallback: Callback {
    private let limit: Int

    init(limit: Int) {
        self.limit = limit
    }

    func onStep(locals: CallbackLocals) -> Bool {
        locals.numTimesteps < limit
    }
}
