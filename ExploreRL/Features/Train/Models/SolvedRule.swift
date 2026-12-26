nonisolated enum SolvedRule {
    static let episodes = 100

    static func isMet(averageReward: Double?, episodeCount: Int, goal: Double?) -> Bool {
        guard let averageReward, let goal else { return false }
        return episodeCount >= episodes && averageReward >= goal
    }
}

nonisolated extension TrainingState {
    func isSolved(goal: Double?) -> Bool {
        SolvedRule.isMet(averageReward: meanReward, episodeCount: episodeCount, goal: goal)
    }
}

nonisolated extension TrainingResults {
    func isSolved(goal: Double?) -> Bool {
        SolvedRule.isMet(averageReward: meanReward, episodeCount: episodeCount, goal: goal)
    }
}
