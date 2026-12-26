import Foundation

/// The single JSON file that held a whole agent before summaries, and that exported agents still use.
nonisolated struct SessionDocument: Codable {
    var session: SavedSession
    var history: TrainingHistory

    private enum CodingKeys: String, CodingKey {
        case trainingState
    }

    init(session: SavedSession, history: TrainingHistory) {
        self.session = session
        self.history = history
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let state = try c.decode(TrainingState.self, forKey: .trainingState)
        session = try SavedSession(from: decoder, results: state.results)
        history = state.history
    }

    func encode(to encoder: any Encoder) throws {
        try session.encode(to: encoder)
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(
            TrainingState(results: session.results, history: history), forKey: .trainingState)
    }
}
