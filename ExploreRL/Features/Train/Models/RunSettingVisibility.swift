import Foundation

enum RunSettingVisibility {
    static func shows(
        hyperparameter id: String, config: TrainingConfig, observesImages: Bool
    ) -> Bool {
        let accessor = HyperparameterAccessor(config: config)
        let schedule = config.algorithm.isTabular
            ? "constant" : accessor.stringValue(for: "learningRateSchedule")
        switch id {
        case "gradientSteps": return accessor.stringValue(for: "gradientStepsMode") == "fixed"
        case "learningRateFinal": return schedule == "linear"
        case "learningRateDecayRate": return schedule == "exponential"
        case "learningRateMinValue": return schedule == "cosine"
        case "learningRateMilestones", "learningRateGamma": return schedule == "step"
        case "warmupFraction", "warmupInitialValue": return accessor.boolValue(for: "warmupEnabled")
        case "autoEntropyInit", "optimizerEntropyBeta1", "optimizerEntropyBeta2",
            "optimizerEntropyEps":
            return config.sac.autoEntropyTuning
        case "fixedEntCoef": return !config.sac.autoEntropyTuning
        case "targetEntropy": return config.sac.useTargetEntropy
        case "clipRangeVf": return config.ppo.clipRangeVfEnabled
        case "targetKL": return config.ppo.targetKLEnabled
        case "criticNetArch": return config.sac.useSeparateNetworks
        case "useSDEAtWarmup", "sdeSampleFreq", "logStdInit", "fullStd", "clipMean":
            return accessor.boolValue(for: "useSDE")
        case "actionNoiseStd": return config.td3.actionNoiseType != "none"
        case "ouTheta", "ouDt", "ouInitialNoise": return config.td3.actionNoiseType == "ou"
        case "normalizeImages", "criticNormalizeImages": return observesImages
        default: return true
        }
    }

    static func shows(environment id: String, settings: [String: SettingValue]) -> Bool {
        switch id {
        case "success_rate": settings["is_slippery"]?.boolValue ?? true
        case "wind_power", "turbulence_power": settings["enable_wind"]?.boolValue ?? true
        case "obs_size": settings["obs_resize"]?.boolValue ?? true
        case "obs_stack_size", "obs_stack_padding", "obs_replay_stack_compression":
            settings["obs_frame_stack"]?.boolValue ?? true
        default: true
        }
    }
}
