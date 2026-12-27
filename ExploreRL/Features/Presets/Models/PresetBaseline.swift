import Foundation

/// What a preset is compared with.
struct PresetBaseline: Identifiable, Equatable {
    let id: String
    let name: String
    let settings: ComparedSettings

    static func options(
        for preset: EnvironmentPreset, among choices: [EnvironmentPreset],
        current: ComparedSettings?
    ) -> [PresetBaseline] {
        let algorithm = preset.config.algorithm
        let defaults = EnvironmentPreset.defaults(
            for: preset.environmentID, algorithm: algorithm)
        var options: [PresetBaseline] = []
        if preset.id != defaults.id {
            options.append(
                PresetBaseline(
                    id: "defaults", name: "\(algorithm.rawValue) defaults",
                    settings: ComparedSettings(defaults)))
        }
        if let current, !preset.matches(current) {
            options.append(
                PresetBaseline(id: "current", name: "Current settings", settings: current))
        }
        options += choices.filter { $0.id != preset.id && $0.id != defaults.id }.map {
            PresetBaseline(
                id: $0.id.uuidString, name: $0.name, settings: ComparedSettings($0))
        }
        return options
    }
}
