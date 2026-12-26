import Foundation

extension RunSettingTopic {
    func summary(for config: TrainingConfig) -> String {
        let accessor = HyperparameterAccessor(config: config)
        switch self {
        case .learningRate:
            return SettingNumberStyle.plain.text(
                config.algorithm.isTabular
                    ? accessor.doubleValue(for: "learningRate")
                    : Double(decimal: accessor.floatValue(for: "learningRate")))
        case .exploration:
            return explorationSummary(for: config)
        case .updates:
            return accessor.intValue(for: "batchSize").formatted()
        case .discount:
            return SettingNumberStyle.plain.text(accessor.doubleValue(for: "gamma"))
        case .policy:
            return "Clip \(SettingNumberStyle.plain.text(config.ppo.clipRange))"
        case .entropy:
            return config.sac.autoEntropyTuning
                ? "Automatic"
                : SettingNumberStyle.plain.text(Double(decimal: config.sac.fixedEntCoef))
        case .network:
            return accessor.stringValue(for: "netArch")
                .split(separator: ",").joined(separator: " × ")
        case .replayBuffer:
            return accessor.intValue(for: "bufferSize").formatted()
        }
    }

    private func explorationSummary(for config: TrainingConfig) -> String {
        let percent = SettingNumberStyle.percent
        switch config.algorithm {
        case .qLearning, .sarsa:
            return "\(percent.text(config.tabular.epsilon)) to \(percent.text(config.tabular.minEpsilon))"
        case .dqn:
            return "\(percent.text(config.dqn.explorationInitialEps)) to \(percent.text(config.dqn.explorationFinalEps))"
        case .ppo:
            return config.ppo.useSDE ? "State-dependent" : "Standard"
        case .sac:
            return config.sac.useSDE ? "State-dependent" : "Standard"
        case .td3:
            return config.td3.actionNoiseType == "none"
                ? "Off"
                : "Noise \(SettingNumberStyle.plain.text(Double(decimal: config.td3.actionNoiseStd)))"
        }
    }
}
