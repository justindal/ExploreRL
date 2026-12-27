import Foundation

extension EnvironmentPreset {
    /// The preset with only the values that the run settings would accept.
    ///
    /// Anything else, such as a value of another kind, goes back to its default.
    func limited() -> EnvironmentPreset {
        EnvironmentPreset(
            id: id, name: name, environmentID: environmentID, config: limitedConfig,
            settings: limitedSettings, modifiedAt: modifiedAt)
    }

    private var limitedConfig: TrainingConfig {
        var limited = Self.defaults(for: environmentID, algorithm: config.algorithm).config
        limited.totalTimesteps = min(
            TrainingLengthScale.maximumSteps, max(1, config.totalTimesteps))
        limited.earlyStopping = config.earlyStopping.limited
        if SettingValidation.message(for: "seed", text: config.seed) == nil {
            limited.seed = config.seed
        }
        let accessor = HyperparameterAccessor(config: config)
        for definition in HyperparameterConfig.definitions(for: config.algorithm) {
            let control = RunSettingControl(definition, config: config)
            guard let value = control.limited(accessor.value(for: definition), id: definition.id)
            else { continue }
            HyperparameterAccessor.set(value, id: definition.id, on: &limited)
        }
        return limited
    }

    private var limitedSettings: [String: SettingValue] {
        EnvSettingsConfig.settings(for: environmentID).reduce(into: [:]) { limited, definition in
            let value = settings[definition.id].flatMap {
                RunSettingControl(definition).limited($0, for: definition)
            }
            limited[definition.id] = value ?? definition.defaultValue
        }
    }
}

extension EarlyStopSettings {
    fileprivate var limited: EarlyStopSettings {
        var limited = self
        limited.patience = min(max(patience, 0.01), 1)
        limited.minutes = min(max(minutes, 1), 10_000)
        return limited
    }
}

extension RunSettingControl {
    fileprivate func limited(_ value: HyperparameterValue, id: String) -> HyperparameterValue? {
        switch (value, kind) {
        case (.number(let value), .number(let format)): .number(format.limited(value))
        case (.float(let value), .number(let format)):
            .float(Float(format.limited(Double(decimal: value))))
        case (.whole(let value), .number(let format)):
            .whole(Int(format.limited(Double(value))))
        case (.flag, .toggle): value
        case (.text(let text), .choice(let options)): options.contains(text) ? value : nil
        case (.text(let text), .text):
            SettingValidation.message(for: id, text: text) == nil ? value : nil
        default: nil
        }
    }

    fileprivate func limited(
        _ value: SettingValue, for definition: SettingDefinition
    ) -> SettingValue? {
        switch (value, definition.defaultValue, kind) {
        case (.float(let value), .float, .number(let format)):
            .float(Float(format.limited(Double(decimal: value))))
        case (.int(let value), .int, .number(let format)):
            .int(Int(format.limited(Double(value))))
        case (.bool, .bool, _): value
        case (.string(let text), .string, .choice(let options)):
            options.contains(text) ? value : nil
        case (.string(let text), .string, .text):
            SettingValidation.message(for: definition.id, text: text) == nil ? value : nil
        default: nil
        }
    }
}
