/// The episodes of a run so far, with the rewards of the latest ones.
nonisolated struct EpisodeTally: Equatable, Sendable {
    private(set) var count = 0
    private(set) var recentRewards: [Double] = []

    init() {}

    init(_ state: TrainingState) {
        count = state.episodeCount
        recentRewards = Array(state.rewardHistory.suffix(SolvedRule.episodes))
    }

    var averageReward: Double? {
        recentRewards.isEmpty
            ? nil : recentRewards.reduce(0, +) / Double(recentRewards.count)
    }

    /// The average reward once enough episodes are in it.
    var score: Double? {
        count >= RunCheckpoint.minimumEpisodes ? averageReward : nil
    }

    mutating func record(_ reward: Double) {
        count += 1
        guard reward.isFinite else { return }
        recentRewards.append(reward)
        if recentRewards.count > SolvedRule.episodes { recentRewards.removeFirst() }
    }
}
