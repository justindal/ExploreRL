import Gymnazo

extension [SavedSession] {
    /// The best agent that solved each environment, under every ID that shares its title.
    func solvedAgents(in specs: [EnvSpec]) -> [String: SavedSession] {
        let specsByID = Dictionary(specs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var best: [String: SavedSession] = [:]
        for session in self {
            guard let spec = specsByID[session.environmentID],
                session.results.isSolved(goal: spec.rewardThreshold)
            else { continue }
            if let other = best[spec.title], other.solvingRank >= session.solvingRank { continue }
            best[spec.title] = session
        }
        return specs.reduce(into: [:]) { agents, spec in agents[spec.id] = best[spec.title] }
    }
}

extension SavedSession {
    fileprivate var solvingRank: (Int, Double) {
        (SessionCompatibility.issue(with: self) == nil ? 1 : 0, results.meanReward ?? -.infinity)
    }
}
