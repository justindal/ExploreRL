//
//  TrainingConfig.swift
//  ExploreRL
//

import Foundation

nonisolated struct TrainingConfig: Equatable, Codable {
    var algorithm: AlgorithmType = .qLearning
    var totalTimesteps: Int = 100_000
    var evalFrequency: Int = 5000
    var evalEpisodes: Int = 10
    var seed: String = ""
    var renderDuringTraining: Bool = true
    var renderFPS: Int = 60
    var checkpoints = CheckpointSettings()
    var earlyStopping = EarlyStopSettings()

    var tabular: TabularHyperparameters = TabularHyperparameters()
    var dqn: DQNHyperparameters = DQNHyperparameters()
    var ppo: PPOHyperparameters = PPOHyperparameters()
    var sac: SACHyperparameters = SACHyperparameters()
    var td3: TD3Hyperparameters = TD3Hyperparameters()

    var seedValue: UInt64? {
        let trimmed = seed.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        return UInt64(trimmed)
    }

    init() {}

    /// Takes over the settings that can change while the agent trains.
    mutating func adoptRunOptions(of other: TrainingConfig) {
        renderDuringTraining = other.renderDuringTraining
        renderFPS = other.renderFPS
        checkpoints = other.checkpoints
        earlyStopping = other.earlyStopping
    }

    private enum CodingKeys: String, CodingKey {
        case algorithm
        case totalTimesteps
        case evalFrequency
        case evalEpisodes
        case seed
        case renderDuringTraining
        case renderFPS
        case checkpoints
        case earlyStopping
        case tabular
        case dqn
        case ppo
        case sac
        case td3
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case renderDelay
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        algorithm = try c.decodeIfPresent(AlgorithmType.self, forKey: .algorithm) ?? .qLearning
        totalTimesteps = try c.decodeIfPresent(Int.self, forKey: .totalTimesteps) ?? 100_000
        evalFrequency = try c.decodeIfPresent(Int.self, forKey: .evalFrequency) ?? 5000
        evalEpisodes = try c.decodeIfPresent(Int.self, forKey: .evalEpisodes) ?? 10
        seed = try c.decodeIfPresent(String.self, forKey: .seed) ?? ""
        renderDuringTraining =
            try c.decodeIfPresent(Bool.self, forKey: .renderDuringTraining) ?? true
        if let fps = try c.decodeIfPresent(Int.self, forKey: .renderFPS) {
            renderFPS = max(0, min(120, fps))
        } else {
            let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
            if let delay = try legacy.decodeIfPresent(Int.self, forKey: .renderDelay) {
                if delay <= 0 {
                    renderFPS = 0
                } else {
                    let fps = Int((1000.0 / Double(delay)).rounded())
                    renderFPS = max(1, min(120, fps))
                }
            } else {
                renderFPS = 60
            }
        }
        checkpoints =
            try c.decodeIfPresent(CheckpointSettings.self, forKey: .checkpoints) ?? CheckpointSettings()
        earlyStopping =
            try c.decodeIfPresent(EarlyStopSettings.self, forKey: .earlyStopping)
            ?? EarlyStopSettings()
        tabular =
            try c.decodeIfPresent(TabularHyperparameters.self, forKey: .tabular)
            ?? TabularHyperparameters()
        dqn = try c.decodeIfPresent(DQNHyperparameters.self, forKey: .dqn) ?? DQNHyperparameters()
        ppo = try c.decodeIfPresent(PPOHyperparameters.self, forKey: .ppo) ?? PPOHyperparameters()
        sac = try c.decodeIfPresent(SACHyperparameters.self, forKey: .sac) ?? SACHyperparameters()
        td3 = try c.decodeIfPresent(TD3Hyperparameters.self, forKey: .td3) ?? TD3Hyperparameters()
    }
}
