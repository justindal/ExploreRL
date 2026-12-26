import Foundation
import Gymnazo

@MainActor
@Observable
final class HomeViewModel {
    private(set) var sessions: [SavedSession] = []
    private(set) var week: HomeWeek?
    private let storage = SessionStorage.shared

    var recentSessions: [SavedSession] { Array(sessions.prefix(6)) }

    func loadSessions() {
        sessions = storage.listSessions()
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
