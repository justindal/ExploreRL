import Foundation

extension RunSettingTopic {
    func summary(for config: TrainingConfig) -> String {
        let accessor = HyperparameterAccessor(config: config)
        switch self {
        case .learningRate:
            return learningRateSummary(for: config)
        case .exploration:
            return explorationSummary(for: config)
        case .updates:
            return accessor.intValue(for: "batchSize").formatted()
        case .discount:
            return SettingNumberStyle.plain.text(accessor.doubleValue(for: "gamma"))
        case .upgrades:
            let names = config.dqn.upgradeNames
            return switch names.count {
            case 0: "Off"
            case 1, 2: names.joined(separator: ", ")
            default: "\(names.count) on"
            }
        case .policy:
            return "Clip \(SettingNumberStyle.plain.text(config.ppo.clipRange))"
        case .entropy:
            return config.sac.autoEntropyTuning
                ? "Automatic"
                : SettingNumberStyle.plain.text(Double(decimal: config.sac.fixedEntCoef))
        case .network:
            let layers = accessor.stringValue(for: "netArch").split(separator: ",")
            return layers.count > 3
                ? "\(layers.count) layers" : layers.joined(separator: " × ")
        case .replayBuffer:
            return accessor.intValue(for: "bufferSize").formatted()
        }
    }

    private func learningRateSummary(for config: TrainingConfig) -> String {
        let accessor = HyperparameterAccessor(config: config)
        let plain = SettingNumberStyle.plain
        guard !config.algorithm.isTabular else {
            return plain.text(accessor.doubleValue(for: "learningRate"))
        }
        let number = { (id: String) in Double(decimal: accessor.floatValue(for: id)) }
        let start = number("learningRate")
        let end: Double
        switch accessor.stringValue(for: "learningRateSchedule") {
        case "linear":
            end = number("learningRateFinal")
        case "cosine":
            end = number("learningRateMinValue")
        case "exponential":
            end = start * pow(number("learningRateDecayRate"), 100)
        case "step":
            let drops = LearningRateMilestones.parse(
                accessor.stringValue(for: "learningRateMilestones")
            ).count
            end = start * pow(number("learningRateGamma"), Double(drops))
        default:
            return plain.text(start)
        }
        return "\(plain.text(start)) to \(plain.text(end.rounded(toSignificantDigits: 2)))"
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
