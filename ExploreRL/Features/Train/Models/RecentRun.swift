import Foundation

/// The run whose entry auto-save keeps up to date.
struct RecentRun: Equatable {
    private(set) var id: UUID
    let loadID = UUID()
    private(set) var startedAt: Date
    private(set) var firstEpisode: Int
    let previousElapsed: TimeInterval
    var savedStep: Int?
    var savedReplayData = false

    init(
        id: UUID = UUID(), startedAt: Date = .now, firstEpisode: Int = 0,
        previousElapsed: TimeInterval = 0
    ) {
        self.id = id
        self.startedAt = startedAt
        self.firstEpisode = firstEpisode
        self.previousElapsed = previousElapsed
    }

    init(resuming session: SavedSession, hasReplayData: Bool) {
        self.init(
            id: session.id, startedAt: session.savedAt, firstEpisode: -1,
            previousElapsed: session.activeTrainingSeconds ?? 0)
        savedStep = session.results.currentTimestep
        savedReplayData = hasReplayData
    }

    /// The rest of this run as an entry of its own, once `agent` has been kept from it.
    func branch(from agent: SavedSession) -> RecentRun {
        var run = self
        run.id = UUID()
        run.startedAt = .now
        run.firstEpisode = agent.results.episodeCount
        return run
    }

    func hasFinishedEpisode(in state: TrainingState) -> Bool {
        state.episodeCount > firstEpisode
    }

    func needsFullSave(of state: TrainingState) -> Bool {
        hasFinishedEpisode(in: state)
            && !(savedReplayData && savedStep == state.currentTimestep)
    }
}

nonisolated struct AutoSaveTiming: Sendable {
    var firstSave: Duration
    var interval: Duration

    static let standard = AutoSaveTiming(firstSave: .seconds(30), interval: .seconds(180))
}
