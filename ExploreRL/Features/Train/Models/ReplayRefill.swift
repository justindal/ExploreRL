/// Collecting new replay data before an agent that lost its old data learns again.
nonisolated struct ReplayRefill: Equatable, Sendable {
    var learningResumesAt: Int?
    var isCollecting = false

    private static let minimumSteps = 1_000

    static func steps(learningStarts: Int, batchSize: Int, bufferSize: Int) -> Int {
        min(bufferSize, max(learningStarts, batchSize, minimumSteps))
    }
}

extension TrainingConfig {
    /// The same run, but one that only collects experience.
    ///
    /// A higher `learningStarts` would also hold off learning, but SAC and TD3 take random actions
    /// below it.
    var collectingOnly: TrainingConfig {
        var config = self
        config.dqn.trainFrequency = .max
        config.dqn.trainFrequencyUnit = "step"
        config.sac.trainFrequency = .max
        config.sac.trainFrequencyUnit = "step"
        config.td3.trainFrequency = .max
        config.td3.trainFrequencyUnit = "step"
        return config
    }
}

extension AlgorithmType {
    var usesReplayData: Bool {
        switch self {
        case .dqn, .sac, .td3: true
        case .qLearning, .sarsa, .ppo: false
        }
    }
}
