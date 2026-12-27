import Foundation

/// The conditions of a run with their actual numbers.
nonisolated struct EarlyStopRule: Equatable, Sendable {
    var goal: Double?
    var patience: Int?
    var minutes: Int?

    init?(_ settings: EarlyStopSettings, environmentGoal: Double?, totalTimesteps: Int) {
        goal = settings.stopsAtGoal ? settings.goal ?? environmentGoal : nil
        patience =
            settings.stopsWithoutProgress
            ? settings.patienceSteps(totalTimesteps: totalTimesteps) : nil
        minutes = settings.stopsAfterTime ? settings.minutes : nil
        if goal == nil, patience == nil, minutes == nil { return nil }
    }
}

/// Follows the average reward of a run and tells when a condition is met.
///
/// A run that continues after an early stop gets the full patience and time again, and trains
/// past the goal it already reached.
nonisolated struct EarlyStopTracker: Sendable {
    private let previous: EarlyStop?
    private var bestAverage: Double?
    private var bestStep = 0
    private var episodeCount = 0

    init(_ state: TrainingState) {
        previous = state.earlyStop
        episodeCount = state.episodeCount
        let rewards = state.rewardHistory
        var sum = 0.0
        for (index, reward) in rewards.enumerated() {
            sum += reward
            if index >= SolvedRule.episodes { sum -= rewards[index - SolvedRule.episodes] }
            guard index + 1 >= SolvedRule.episodes else { continue }
            note(sum / Double(SolvedRule.episodes), at: state.rewardStepHistory[index])
        }
    }

    mutating func reason(
        toStopAt step: Int, episodes: EpisodeTally, trainingSeconds: TimeInterval,
        rule: EarlyStopRule
    ) -> EarlyStop.Reason? {
        let average =
            episodes.recentRewards.count >= SolvedRule.episodes ? episodes.averageReward : nil
        if let average, episodes.count != episodeCount {
            episodeCount = episodes.count
            note(average, at: step)
        }
        if let goal = rule.goal, let average, average >= goal,
            previous?.reachedGoal.map({ goal > $0 }) ?? true
        {
            return .goal(goal)
        }
        if let patience = rule.patience, bestAverage != nil,
            step - max(bestStep, previous?.step ?? 0) >= patience
        {
            return .noProgress(steps: patience)
        }
        if let minutes = rule.minutes,
            trainingSeconds - (previous?.trainingSeconds ?? 0) >= Double(minutes) * 60
        {
            return .time(minutes: minutes)
        }
        return nil
    }

    func stop(for reason: EarlyStop.Reason, at step: Int, trainingSeconds: TimeInterval) -> EarlyStop {
        var goals = [previous?.reachedGoal].compactMap(\.self)
        if case .goal(let goal) = reason { goals.append(goal) }
        return EarlyStop(
            reason: reason, step: step, trainingSeconds: trainingSeconds, reachedGoal: goals.max())
    }

    private mutating func note(_ average: Double, at step: Int) {
        if let bestAverage {
            guard average > bestAverage + max(1, abs(bestAverage)) * 1e-9 else { return }
        }
        bestAverage = average
        bestStep = step
    }
}
