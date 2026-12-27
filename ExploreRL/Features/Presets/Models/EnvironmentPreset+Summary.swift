import Foundation

extension EnvironmentPreset {
    var summary: String {
        "\(config.algorithm.rawValue), \(config.totalTimesteps.formatted()) steps"
    }

    /// The summary, followed by how many settings aren't at their defaults.
    var detailedSummary: String {
        switch changeCount {
        case 0: summary
        case 1: "\(summary), 1 change"
        default: "\(summary), \(changeCount.formatted()) changes"
        }
    }

    var topics: [SettingsComparison.OwnTopic] {
        let run = SettingsComparison.OwnTopic(
            title: "Training length", summary: "\(config.totalTimesteps.formatted()) steps",
            facts: [])
        let earlyStopping = SettingsComparison.OwnTopic(
            title: "Early stopping", summary: config.earlyStopping.details, facts: [])
        let learning = SettingsComparison.ownTopics(
            config, observesImages: ComparedSettings(self).observesImages)
        return [run, earlyStopping] + learning + [environmentTopic].compactMap(\.self)
    }

    private var changeCount: Int {
        let defaults = Self.defaults(for: environmentID, algorithm: config.algorithm)
        return SettingsComparison(AgentPair(ComparedSettings(defaults), ComparedSettings(self)))
            .groups.reduce(0) { $0 + $1.rows.count }
    }

    private var environmentTopic: SettingsComparison.OwnTopic? {
        let settings = completeSettings
        let definitions = EnvSettingsConfig.settings(for: environmentID).filter {
            RunSettingVisibility.shows(environment: $0.id, settings: settings)
        }
        let changed = definitions.count { settings[$0.id] != $0.defaultValue }
        let facts = definitions.compactMap { definition in
            settings[definition.id].map {
                SessionFact(
                    definition.id == "seed" ? "Environment seed" : definition.label,
                    SettingText($0, definition: definition).text)
            }
        }
        guard facts.count > 1 else { return nil }
        return SettingsComparison.OwnTopic(
            title: "Environment", summary: changed == 0 ? "Defaults" : "\(changed) changed",
            facts: facts)
    }
}
