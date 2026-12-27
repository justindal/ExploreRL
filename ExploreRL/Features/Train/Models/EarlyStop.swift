import Foundation

/// Where and why a run ended before its last step.
nonisolated struct EarlyStop: Equatable, Codable, Sendable {
    enum Reason: Equatable, Codable, Sendable {
        case goal(Double)
        case noProgress(steps: Int)
        case time(minutes: Int)
    }

    var reason: Reason
    var step: Int
    var trainingSeconds: TimeInterval
    /// The highest goal that already ended the run, so that training on doesn't end at it again.
    var reachedGoal: Double?
}

extension EarlyStop {
    var title: String {
        switch reason {
        case .goal: "Goal reached"
        case .noProgress: "No progress"
        case .time: "Time limit"
        }
    }

    var summary: String {
        switch reason {
        case .goal(let goal): "Reached an average of \(goal.rewardText)"
        case .noProgress(let steps): "No better average in \(steps.formatted()) steps"
        case .time(let minutes): "Trained for \(minutes.formatted()) min"
        }
    }

    func explanation(totalTimesteps: Int) -> String {
        let place = "Stopped early at \(step.formatted()) of \(totalTimesteps.formatted()) steps"
        return switch reason {
        case .goal(let goal):
            "\(place), because its average reward reached \(goal.rewardText)."
        case .noProgress(let steps):
            "\(place), because its average reward hadn't improved for \(steps.formatted()) steps."
        case .time(let minutes):
            "\(place), because it had trained for \(minutes.formatted()) min."
        }
    }
}

nonisolated extension TrainingState {
    /// Why the run ended where it is now, or `nil` if it wasn't stopped or has trained on since.
    var currentEarlyStop: EarlyStop? { earlyStop?.step == currentTimestep ? earlyStop : nil }

    func hasFinished(totalTimesteps: Int) -> Bool {
        currentEarlyStop != nil || currentTimestep >= totalTimesteps
    }
}

nonisolated extension TrainingResults {
    var currentEarlyStop: EarlyStop? { earlyStop?.step == currentTimestep ? earlyStop : nil }

    func hasFinished(totalTimesteps: Int) -> Bool {
        currentEarlyStop != nil || currentTimestep >= totalTimesteps
    }
}
