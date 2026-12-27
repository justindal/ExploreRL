import Foundation

/// The environment and training settings to start a run with.
///
/// How a run is shown and kept, such as live view and checkpoints, isn't part of a preset.
nonisolated struct EnvironmentPreset: Identifiable, Equatable, Codable, Sendable {
    static let currentFormatVersion = 1

    var id: UUID
    var name: String
    let environmentID: String
    let config: TrainingConfig
    let settings: [String: SettingValue]
    var modifiedAt: Date

    init(
        id: UUID = UUID(), name: String, environmentID: String, config: TrainingConfig,
        settings: [String: SettingValue], modifiedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.environmentID = environmentID
        self.config = config.keepingViewOptions(of: TrainingConfig())
        self.settings = settings.filter { !$0.key.hasPrefix("_") }
        self.modifiedAt = modifiedAt
    }

    private enum CodingKeys: String, CodingKey {
        case formatVersion
        case id
        case name
        case environmentID
        case config
        case settings
        case modifiedAt
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        guard try c.decode(Int.self, forKey: .formatVersion) <= Self.currentFormatVersion else {
            throw PresetError.newerVersion
        }
        self.init(
            id: try c.decode(UUID.self, forKey: .id),
            name: try c.decode(String.self, forKey: .name),
            environmentID: try c.decode(String.self, forKey: .environmentID),
            config: try c.decode(TrainingConfig.self, forKey: .config),
            settings: try c.decode([String: SettingValue].self, forKey: .settings),
            modifiedAt: try c.decode(Date.self, forKey: .modifiedAt))
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(Self.currentFormatVersion, forKey: .formatVersion)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(environmentID, forKey: .environmentID)
        try c.encode(config, forKey: .config)
        try c.encode(settings, forKey: .settings)
        try c.encode(modifiedAt, forKey: .modifiedAt)
    }
}

nonisolated extension TrainingConfig {
    func keepingViewOptions(of other: TrainingConfig) -> TrainingConfig {
        var config = self
        config.renderDuringTraining = other.renderDuringTraining
        config.renderFPS = other.renderFPS
        config.checkpoints = other.checkpoints
        return config
    }
}

extension EnvironmentPreset {
    init(name: String, settings: ComparedSettings) {
        self.init(
            name: name, environmentID: settings.environmentID, config: settings.config,
            settings: settings.environment)
    }

    /// The environment settings with the defaults of those the preset doesn't mention.
    var completeSettings: [String: SettingValue] {
        EnvSettingsConfig.defaults(for: environmentID).merging(settings) { $1 }
    }

    func matches(_ settings: ComparedSettings) -> Bool {
        ComparedSettings(self).matches(settings)
    }
}
