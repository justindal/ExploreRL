import Foundation

extension EnvironmentPreset {
    static func defaults(
        for environmentID: String, algorithm: AlgorithmType? = nil
    ) -> EnvironmentPreset {
        var config = EnvironmentDefaults.config(for: environmentID)
        if let algorithm, algorithm != config.algorithm {
            config.algorithm = algorithm
            config.totalTimesteps = EnvironmentDefaults.totalTimestepsDefault(
                for: environmentID, algorithm: algorithm)
        }
        return EnvironmentPreset(
            id: defaultsID, name: "Defaults", environmentID: environmentID, config: config,
            settings: EnvSettingsConfig.defaults(for: environmentID))
    }

    static func builtIn(for environmentID: String) -> [EnvironmentPreset] {
        let defaults = defaults(for: environmentID)
        guard environmentID == MetroRunnerSettings.id else { return [defaults] }
        let longer = MetroRunnerTrainingPreset.longerRollout
        return [
            defaults,
            EnvironmentPreset(
                id: longerRolloutID, name: longer.rawValue, environmentID: environmentID,
                config: longer.applying(to: defaults.config, currentStep: 0),
                settings: defaults.settings),
        ]
    }

    var isBuiltIn: Bool { [Self.defaultsID, Self.longerRolloutID].contains(id) }

    private static let defaultsID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
    private static let longerRolloutID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))
}
