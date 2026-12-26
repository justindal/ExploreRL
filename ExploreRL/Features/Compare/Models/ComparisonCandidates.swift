struct ComparisonCandidates {
    let saved: [SavedSession]
    let recentRuns: [SavedSession]

    init(for agent: SavedSession, saved: [SavedSession], recentRuns: [SavedSession]) {
        let matches = { (other: SavedSession) in
            other.environmentID == agent.environmentID && other.id != agent.id
        }
        self.saved = saved.filter(matches)
        self.recentRuns = recentRuns.filter(matches)
    }

    var isEmpty: Bool { saved.isEmpty && recentRuns.isEmpty }
}
