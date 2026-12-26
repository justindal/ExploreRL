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
    private let storage = SessionStorage.shared

    var recentSessions: [SavedSession] { Array(sessions.prefix(6)) }

    func loadSessions(specs: [EnvSpec]) {
        sessions = storage.listSessions()
        let titles = Dictionary(specs.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        let goals = Dictionary(
            specs.compactMap { spec in spec.rewardThreshold.map { (spec.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        collection =
            sessions.isEmpty || specs.isEmpty
            ? nil : HomeCollection(specs: specs, sessions: sessions)
        play = HomePlay(sessions: sessions)
        lessons = HomeLesson.picks(for: sessions.first, titles: titles)
        closeAgents = HomeCloseAgent.ranked(sessions, goals: goals)
    }

    func closeAgent(besides environmentID: String?) -> HomeCloseAgent? {
        closeAgents.first { $0.session.environmentID != environmentID }
    }

    func isBest(_ session: SavedSession) -> Bool {
        guard let reward = session.trainingState.meanReward else { return false }
        return sessions.allSatisfy {
            $0.environmentID != session.environmentID
                || ($0.trainingState.meanReward ?? -.infinity) <= reward
        }
    }

    func suggestion(in specs: [EnvSpec], currentRunID: String?) -> EnvSpec? {
        let used = Set(sessions.map(\.environmentID) + [currentRunID].compactMap(\.self))
        return HomeSuggestion.next(in: specs, excluding: used)
    }
}
