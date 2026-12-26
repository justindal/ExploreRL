import Foundation

enum RunSettingTitles {
    static func title(for definition: HyperparameterDefinition, config: TrainingConfig) -> String {
        switch definition.id {
        case "learningRate" where hasMovingLearningRate(config):
            "Start"
        case "netArch" where config.algorithm == .sac && config.sac.useSeparateNetworks:
            "Actor layers"
        default:
            title(for: definition)
        }
    }

    static func title(for definition: HyperparameterDefinition) -> String {
        titles[definition.id] ?? definition.label
    }

    static func explainsItself(_ id: String) -> Bool {
        id.hasPrefix("optimizer") || selfExplanatory.contains(id)
    }

    private static func hasMovingLearningRate(_ config: TrainingConfig) -> Bool {
        guard !config.algorithm.isTabular else { return false }
        return HyperparameterAccessor(config: config).stringValue(for: "learningRateSchedule")
            != "constant"
    }

    private static let selfExplanatory: Set<String> = [
        "learningRate", "learningRateSchedule", "learningRateFinal", "learningRateMinValue",
        "warmupEnabled", "gamma", "epsilon", "minEpsilon", "explorationInitialEps",
        "explorationFinalEps", "explorationFraction", "bufferSize", "activation",
        "criticActivation", "trainFrequencyUnit",
    ]

    private static let titles = [
        "learningRate": "Learning rate",
        "learningRateSchedule": "Schedule",
        "learningRateFinal": "End",
        "learningRateDecayRate": "Decay rate",
        "learningRateMinValue": "Lowest",
        "learningRateMilestones": "Drop at",
        "learningRateGamma": "Drop to",
        "warmupEnabled": "Warm up first",
        "warmupFraction": "Warm-up length",
        "warmupInitialValue": "Warm up from",
        "epsilon": "Start",
        "minEpsilon": "End",
        "epsilonDecay": "Decay per episode",
        "explorationInitialEps": "Start",
        "explorationFinalEps": "End",
        "explorationFraction": "Reach the end by",
        "actionNoiseType": "Action noise",
        "actionNoiseStd": "Noise size",
        "ouTheta": "Pull to center",
        "ouDt": "Noise time step",
        "ouInitialNoise": "Starting noise",
        "useSDE": "State-dependent exploration",
        "useSDEAtWarmup": "Use it before learning starts",
        "sdeSampleFreq": "Steps between new noise",
        "logStdInit": "Starting log deviation",
        "fullStd": "Full deviation",
        "clipMean": "Mean limit",
        "batchSize": "Batch size",
        "nSteps": "Steps per rollout",
        "nEpochs": "Passes over each rollout",
        "maxGradNorm": "Gradient limit",
        "learningStarts": "Steps before learning",
        "trainFrequency": "Learn every",
        "trainFrequencyUnit": "Counted in",
        "gradientStepsMode": "Updates each time",
        "gradientSteps": "Number of updates",
        "gamma": "Discount factor",
        "gaeLambda": "Advantage smoothing",
        "tau": "Soft update",
        "targetUpdateInterval": "Steps between updates",
        "policyDelay": "Policy delay",
        "targetPolicyNoise": "Target noise",
        "targetNoiseClip": "Target noise limit",
        "clipRange": "Clip range",
        "normalizeAdvantage": "Normalize advantage",
        "entCoef": "Entropy bonus",
        "targetKLEnabled": "Stop early",
        "targetKL": "Stop at divergence",
        "vfCoef": "Value loss weight",
        "clipRangeVfEnabled": "Clip value updates",
        "clipRangeVf": "Value clip range",
        "autoEntropyTuning": "Tune automatically",
        "autoEntropyInit": "Starting entropy weight",
        "fixedEntCoef": "Entropy weight",
        "useTargetEntropy": "Set a target",
        "targetEntropy": "Target entropy",
        "netArch": "Layers",
        "activation": "Activation",
        "normalizeImages": "Normalize images",
        "useSeparateNetworks": "Separate critic layers",
        "criticNetArch": "Critic layers",
        "criticActivation": "Critic activation",
        "criticNormalizeImages": "Normalize critic images",
        "nCritics": "Critics",
        "shareFeaturesExtractor": "Share feature layers",
        "orthoInit": "Orthogonal start",
        "bufferSize": "Steps remembered",
        "optimizeMemoryUsage": "Save memory",
        "handleTimeoutTermination": "Handle time limits",
        "doubleQ": "Double DQN",
        "targetSteps": "Reward steps",
        "prioritizedReplay": "Prioritized replay",
        "dueling": "Dueling network",
        "optimizerBeta1": "Beta 1",
        "optimizerBeta2": "Beta 2",
        "optimizerEps": "Epsilon",
        "optimizerActorBeta1": "Actor beta 1",
        "optimizerActorBeta2": "Actor beta 2",
        "optimizerActorEps": "Actor epsilon",
        "optimizerCriticBeta1": "Critic beta 1",
        "optimizerCriticBeta2": "Critic beta 2",
        "optimizerCriticEps": "Critic epsilon",
        "optimizerEntropyBeta1": "Entropy beta 1",
        "optimizerEntropyBeta2": "Entropy beta 2",
        "optimizerEntropyEps": "Entropy epsilon",
    ]
}
