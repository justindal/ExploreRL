import Foundation

struct HomePlay: Equatable {
    struct Entry: Identifiable, Equatable {
        let game: PlayGame
        let opponent: SavedSession?

        var id: String { opponent?.id.uuidString ?? game.id }
        var title: String { opponent?.name ?? game.title }
        var action: String { opponent == nil ? "Play" : "Race" }

        var detail: String {
            guard let opponent else { return "Play on your own" }
            return opponent.results.meanReward.map { "\($0.scoreText) average" }
                ?? opponent.algorithmType.rawValue
        }
    }

    static let agentLimit = 6

    let entries: [Entry]

    var hasAgents: Bool { entries.contains { $0.opponent != nil } }

    var title: String { hasAgents ? "Agents you can play against" : "Play a game" }

    var note: String? {
        hasAgents
            ? nil : "Save an agent for any of these and you can race it from the same start."
    }

    init(sessions: [SavedSession]) {
        let agents = sessions.compactMap { session -> Entry? in
            guard SessionCompatibility.issue(with: session) == nil else { return nil }
            return session.playGame.map { Entry(game: $0, opponent: session) }
        }
        let covered = Set(agents.map(\.game))
        entries = agents.prefix(Self.agentLimit)
            + PlayGame.allCases.filter { !covered.contains($0) }
            .map { Entry(game: $0, opponent: nil) }
    }
}
