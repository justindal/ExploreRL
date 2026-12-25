import Foundation

struct TrainingSpeed: Codable, Equatable, Sendable {
    static let measuredEnvironmentID = "CartPole"

    var measuredAt: Date
    var secondsPerStep: Double
    var secondsPerUpdate: Double

    func duration(of config: TrainingConfig) -> TimeInterval {
        Double(config.totalTimesteps) * secondsPerStep
            + Double(config.dqnUpdateCount) * secondsPerUpdate
    }

    func durationWithRendering(of config: TrainingConfig) -> TimeInterval {
        let base = duration(of: config)
        guard config.renderFPS > 0 else { return base }
        return base + Double(config.totalTimesteps) / Double(config.renderFPS)
    }

    var measuredDuration: TimeInterval {
        duration(of: EnvironmentDefaults.config(for: Self.measuredEnvironmentID))
    }
}

extension TrainingConfig {
    var dqnUpdateCount: Int {
        let collected = max(0, totalTimesteps - dqn.learningStarts)
        switch dqn.gradientStepsMode {
        case .asCollectedSteps: return collected
        case .fixed: return collected / max(1, dqn.trainFrequency) * max(1, dqn.gradientSteps)
        }
    }
}
