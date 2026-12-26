import Foundation

enum RunSettingTopic: String, CaseIterable, Identifiable {
    case learningRate
    case exploration
    case updates
    case discount
    case upgrades
    case policy
    case entropy
    case network
    case replayBuffer

    struct Section: Identifiable {
        let title: String?
        let settingIDs: [String]

        var id: String { title ?? "" }
    }

    var id: Self { self }

    var title: String {
        switch self {
        case .learningRate: "Learning rate"
        case .exploration: "Exploration"
        case .updates: "Batch size"
        case .discount: "Discount factor"
        case .upgrades: "DQN upgrades"
        case .policy: "Policy updates"
        case .entropy: "Entropy"
        case .network: "Network"
        case .replayBuffer: "Replay buffer"
        }
    }

    func explanation(for algorithm: AlgorithmType) -> String {
        switch self {
        case .learningRate:
            "How far each update moves the agent. Higher learns faster but can become unstable."
        case .exploration:
            switch algorithm {
            case .qLearning, .sarsa, .dqn:
                "How often the agent tries a random move instead of its best one."
            case .ppo, .sac, .td3:
                "How much randomness the agent adds to its moves while it trains."
            }
        case .updates:
            "How much experience goes into each update, and how often updates happen."
        case .discount:
            "How much the agent cares about later rewards. Near 1 it plans far ahead."
        case .upgrades:
            "Later improvements to DQN. Which ones help depends on the environment."
        case .policy:
            "How far one round of updates can move the agent from what it did before."
        case .entropy:
            "How strongly the agent is rewarded for keeping its options open."
        case .network:
            switch algorithm {
            case .sac, .td3:
                "\(algorithm.rawValue) trains an actor that picks moves and critics that score them."
            case .qLearning, .sarsa, .dqn, .ppo:
                "Bigger networks can learn harder tasks, but they train more slowly."
            }
        case .replayBuffer:
            "How many past steps the agent remembers and learns from."
        }
    }

    var sections: [Section] {
        switch self {
        case .learningRate:
            [
                Section(title: nil, settingIDs: [
                    "learningRate", "learningRateSchedule", "learningRateFinal",
                    "learningRateDecayRate", "learningRateMinValue", "learningRateMilestones",
                    "learningRateGamma",
                ]),
                Section(title: "Warm-up", settingIDs: [
                    "warmupEnabled", "warmupFraction", "warmupInitialValue",
                ]),
            ]
        case .exploration:
            [
                Section(title: nil, settingIDs: [
                    "epsilon", "minEpsilon", "epsilonDecay", "explorationInitialEps",
                    "explorationFinalEps", "explorationFraction", "actionNoiseType",
                    "actionNoiseStd", "ouTheta", "ouDt", "ouInitialNoise", "useSDE",
                    "useSDEAtWarmup", "sdeSampleFreq", "logStdInit", "fullStd", "clipMean",
                ])
            ]
        case .updates:
            [
                Section(title: nil, settingIDs: [
                    "batchSize", "nSteps", "nEpochs", "maxGradNorm",
                ]),
                Section(title: "Timing", settingIDs: [
                    "learningStarts", "trainFrequency", "trainFrequencyUnit", "gradientStepsMode",
                    "gradientSteps",
                ]),
            ]
        case .discount:
            [
                Section(title: nil, settingIDs: ["gamma", "gaeLambda"]),
                Section(title: "Target network", settingIDs: [
                    "tau", "targetUpdateInterval", "policyDelay", "targetPolicyNoise",
                    "targetNoiseClip",
                ]),
            ]
        case .upgrades:
            [
                Section(title: nil, settingIDs: [
                    "doubleQ", "targetSteps", "prioritizedReplay", "dueling",
                ])
            ]
        case .policy:
            [
                Section(title: nil, settingIDs: [
                    "clipRange", "normalizeAdvantage", "entCoef", "targetKLEnabled", "targetKL",
                ]),
                Section(title: "Value function", settingIDs: [
                    "vfCoef", "clipRangeVfEnabled", "clipRangeVf",
                ]),
            ]
        case .entropy:
            [
                Section(title: nil, settingIDs: [
                    "autoEntropyTuning", "autoEntropyInit", "fixedEntCoef", "useTargetEntropy",
                    "targetEntropy",
                ])
            ]
        case .network:
            [
                Section(title: nil, settingIDs: [
                    "netArch", "activation", "normalizeImages", "useSeparateNetworks",
                    "criticNetArch", "criticActivation", "criticNormalizeImages", "nCritics",
                    "shareFeaturesExtractor", "orthoInit",
                ]),
                Section(title: "Optimizer", settingIDs: [
                    "optimizerBeta1", "optimizerBeta2", "optimizerEps", "optimizerActorBeta1",
                    "optimizerActorBeta2", "optimizerActorEps", "optimizerCriticBeta1",
                    "optimizerCriticBeta2", "optimizerCriticEps", "optimizerEntropyBeta1",
                    "optimizerEntropyBeta2", "optimizerEntropyEps",
                ]),
            ]
        case .replayBuffer:
            [
                Section(title: nil, settingIDs: [
                    "bufferSize", "optimizeMemoryUsage", "handleTimeoutTermination",
                ])
            ]
        }
    }

    var settingIDs: [String] { sections.flatMap(\.settingIDs) }

    static func topics(for algorithm: AlgorithmType) -> [RunSettingTopic] {
        let ids = Set(HyperparameterConfig.definitions(for: algorithm).map(\.id))
        return allCases.filter { !ids.isDisjoint(with: $0.settingIDs) }
    }
}
