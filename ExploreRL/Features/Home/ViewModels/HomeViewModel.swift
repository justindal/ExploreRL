import Foundation
import Gymnazo

@MainActor
@Observable
final class HomeViewModel {
    private(set) var sessions: [SavedSession] = []
    private(set) var collection: HomeCollection?
    private(set) var play = HomePlay(sessions: [])
    private(set) var lessons = HomeLesson.picks(for: nil, titles: [:])
    private var closeAgents: [HomeCloseAgent] = []
    private var latestRun: SavedSession?
    private let storage: SessionStorage

    init(storage: SessionStorage = .shared) {
        self.storage = storage
    }

    var recentSessions: [SavedSession] { Array(sessions.prefix(6)) }

    /// The newest agent that can still play, or the newest one when none can.
    var latestSession: SavedSession? { Self.latest(in: sessions) }

    static func latest(in sessions: [SavedSession]) -> SavedSession? {
        sessions.first { SessionCompatibility.issue(with: $0) == nil } ?? sessions.first
    }

    func loadSessions(specs: [EnvSpec]) {
        let listing = storage.listing()
        sessions = listing.sessions
        latestRun = listing.recentRuns.first
        let titles = Dictionary(specs.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        let goals = Dictionary(
            specs.compactMap { spec in spec.rewardThreshold.map { (spec.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        collection =
            sessions.isEmpty || specs.isEmpty
            ? nil : HomeCollection(specs: specs, sessions: sessions)
        play = HomePlay(sessions: sessions)
        lessons = HomeLesson.picks(for: latestSession, titles: titles)
        closeAgents = HomeCloseAgent.ranked(
            sessions.filter { SessionCompatibility.issue(with: $0) == nil }, goals: goals)
    }

    /// The latest recent run, if it stopped early and nothing else trains in its environment.
    func unfinishedRun(besides environmentID: String?) -> SavedSession? {
        latestRun.flatMap { run in
            run.isUnfinished && run.environmentID != environmentID
                && SessionCompatibility.issue(with: run) == nil ? run : nil
        }
    }

    func closeAgent(besides environmentID: String?) -> HomeCloseAgent? {
        closeAgents.first { $0.session.environmentID != environmentID }
    }

    func isBest(_ session: SavedSession) -> Bool {
        guard let reward = session.results.meanReward else { return false }
        return sessions.allSatisfy {
            $0.environmentID != session.environmentID
                || ($0.results.meanReward ?? -.infinity) <= reward
        }
    }

    func suggestion(in specs: [EnvSpec], currentRunID: String?) -> EnvSpec? {
        let used = Set(sessions.map(\.environmentID) + [currentRunID].compactMap(\.self))
        return HomeSuggestion.next(in: specs, excluding: used)
    }
}
