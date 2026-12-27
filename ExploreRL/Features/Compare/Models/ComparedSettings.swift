/// The settings of an agent or a preset, ready to compare with others for the same environment.
struct ComparedSettings: Equatable {
    let environmentID: String
    let config: TrainingConfig
    let environment: [String: SettingValue]
    var environmentVersion: Int?

    var observesImages: Bool {
        EnvSettingsConfig.settings(for: environmentID).contains(where: \.shapesObservations)
    }

    func matches(_ other: ComparedSettings) -> Bool {
        config.algorithm == other.config.algorithm
            && config.totalTimesteps == other.config.totalTimesteps
            && SettingsComparison(AgentPair(self, other)).isIdentical
    }
}

extension ComparedSettings {
    init(_ agent: SavedSession) {
        var config = agent.trainingConfig
        config.algorithm = agent.algorithmType
        self.init(
            environmentID: agent.environmentID, config: config, environment: agent.envSettings,
            environmentVersion: EnvironmentVersion.recorded(in: agent))
    }

    init(_ preset: EnvironmentPreset) {
        self.init(
            environmentID: preset.environmentID, config: preset.config,
            environment: preset.settings)
    }
}
