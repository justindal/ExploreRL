import Foundation
import Gymnazo
import MLX

@MainActor
final class TrainingSpeedTest {
    enum Failure: LocalizedError {
        case noResult

        var errorDescription: String? {
            "Training didn't finish correctly. Restart the app and try again."
        }
    }

    private static let collectionSteps = 768
    private static let warmUpSteps = 256

    private let targetSeconds: Double
    private var agent: DQN?

    init(targetSeconds: Double = 4) {
        self.targetSeconds = targetSeconds
    }

    func run() async throws -> TrainingSpeed {
        defer {
            agent = nil
            Memory.clearCache()
        }
        let settings = EnvironmentDefaults.config(for: TrainingSpeed.measuredEnvironmentID).dqn
        let recorder = SpeedRecorder(warmUpSteps: Self.warmUpSteps, targetSeconds: targetSeconds)
        try await TrainingDevice.gpu.run {
            try await TrainingDevice.prepare { self.agent = try await Self.makeAgent(settings) }
            try Task.checkCancellation()
            try await self.agent?.learn(
                totalTimesteps: 1_000_000,
                callbacks: LearnCallbacks(
                    onStep: { step, _, _ in
                        recorder.recordStep(step)
                        return !Task.isCancelled && !recorder.isFinished
                    },
                    onTrain: { recorder.recordMetrics($0) },
                    onPhase: { recorder.recordPhase($0) }
                ))
        }
        try Task.checkCancellation()
        let updatesPerStep = Double(settings.gradientSteps) / Double(settings.trainFrequency)
        guard let speed = recorder.speed(updatesPerStep: updatesPerStep, at: .now) else {
            throw Failure.noResult
        }
        return speed
    }

    private static func makeAgent(_ settings: DQNHyperparameters) async throws -> DQN {
        try DQN(
            env: try await Gymnazo.make(TrainingSpeed.measuredEnvironmentID),
            learningRate: ConstantLearningRate(Double(settings.learningRate)),
            policyConfig: DQNPolicyConfig(netArch: settings.netArch),
            config: DQNConfig(
                bufferSize: settings.bufferSize,
                learningStarts: collectionSteps,
                batchSize: settings.batchSize,
                gamma: settings.gamma,
                trainFrequency: TrainFrequency(frequency: settings.trainFrequency, unit: .step),
                gradientSteps: .fixed(settings.gradientSteps),
                targetUpdateInterval: settings.targetUpdateInterval,
                explorationInitialEps: settings.explorationFinalEps,
                explorationFinalEps: settings.explorationFinalEps
            ),
            seed: 0
        )
    }
}
