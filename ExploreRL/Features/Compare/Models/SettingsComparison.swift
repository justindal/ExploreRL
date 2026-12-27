import Foundation

/// The settings that differ between two agents.
///
/// Settings of different algorithms don't match up, so then each agent's own are listed instead.
struct SettingsComparison: Equatable {
    struct OwnTopic: Identifiable, Equatable {
        let title: String
        let summary: String
        let facts: [SessionFact]

        var id: String { title }
    }

    let groups: [ComparisonGroup]
    let ownTopics: AgentPair<[OwnTopic]>?

    var isIdentical: Bool { groups.isEmpty && ownTopics == nil }

    init(_ agents: AgentPair<SavedSession>) {
        self.init(agents.map { ComparedSettings($0) })
    }

    init(_ settings: AgentPair<ComparedSettings>) {
        let configs = settings.map(\.config)
        let observesImages = settings.first.observesImages
        let hasSameAlgorithm = configs.map(\.algorithm).isSame

        var groups = [Self.group("Run", Self.runRows(configs))]
        if hasSameAlgorithm {
            groups += RunSettingTopic.topics(for: configs.first.algorithm).map { topic in
                Self.group(
                    topic.title,
                    Self.rows(topic, configs: configs, observesImages: observesImages))
            }
        }
        groups.append(Self.group("Environment", Self.environmentRows(settings)))
        self.groups = groups.compactMap(\.self)
        ownTopics =
            hasSameAlgorithm
            ? nil : configs.map { Self.ownTopics($0, observesImages: observesImages) }
    }

    private static func group(_ title: String, _ rows: [ComparisonRow?]) -> ComparisonGroup? {
        let rows = rows.compactMap(\.self)
        return rows.isEmpty ? nil : ComparisonGroup(title: title, rows: rows)
    }

    private static func row(_ title: String, _ values: AgentPair<SettingText?>) -> ComparisonRow? {
        guard !values.isSame else { return nil }
        let texts = values.map { $0?.text }
        let usesExactText = texts.isSame
        return ComparisonRow(
            title: title,
            values: values.map { value in
                guard let value else { return .missing("Not used") }
                return ComparisonValue(text: usesExactText ? value.exact : value.text)
            })
    }

    private static func runRows(_ configs: AgentPair<TrainingConfig>) -> [ComparisonRow?] {
        [
            row("Algorithm", configs.map { SettingText($0.algorithm.rawValue) }),
            row("Training steps", configs.map { SettingText($0.totalTimesteps.formatted()) }),
            row("Early stopping", configs.map { SettingText($0.earlyStopping.details) }),
            row(
                "Run seed",
                configs.map { config in
                    let seed = config.seed.trimmingCharacters(in: .whitespacesAndNewlines)
                    return SettingText(seed.isEmpty ? "Random" : seed)
                }),
        ]
    }

    private static func rows(
        _ topic: RunSettingTopic, configs: AgentPair<TrainingConfig>, observesImages: Bool
    ) -> [ComparisonRow?] {
        definitions(in: topic, for: configs.first.algorithm).map { definition in
            let titles = configs.map { RunSettingTitles.title(for: definition, config: $0) }
            return row(
                titles.isSame ? titles.first : RunSettingTitles.title(for: definition),
                configs.map { text(definition, config: $0, observesImages: observesImages) })
        }
    }

    private static func definitions(
        in topic: RunSettingTopic, for algorithm: AlgorithmType
    ) -> [HyperparameterDefinition] {
        let definitions = HyperparameterConfig.definitions(for: algorithm)
        return topic.settingIDs.compactMap { id in definitions.first { $0.id == id } }
    }

    private static func text(
        _ definition: HyperparameterDefinition, config: TrainingConfig, observesImages: Bool
    ) -> SettingText? {
        guard
            RunSettingVisibility.shows(
                hyperparameter: definition.id, config: config, observesImages: observesImages)
        else { return nil }
        return SettingText(definition, config: config)
    }

    static func ownTopics(
        _ config: TrainingConfig, observesImages: Bool
    ) -> [OwnTopic] {
        RunSettingTopic.topics(for: config.algorithm).map { topic in
            OwnTopic(
                title: topic.title, summary: topic.summary(for: config),
                facts: definitions(in: topic, for: config.algorithm).compactMap { definition in
                    text(definition, config: config, observesImages: observesImages).map {
                        SessionFact(
                            RunSettingTitles.title(for: definition, config: config), $0.text)
                    }
                })
        }
    }

    private static func environmentRows(
        _ compared: AgentPair<ComparedSettings>
    ) -> [ComparisonRow?] {
        let definitions = EnvSettingsConfig.settings(for: compared.first.environmentID)
        let settings = compared.map { compared in
            compared.environment.merging(
                EnvSettingsConfig.defaults(for: compared.environmentID)) { own, _ in own }
        }
        let known = definitions.map { definition in
            row(
                definition.id == "seed" ? "Environment seed" : definition.label,
                settings.map { settings in
                    guard RunSettingVisibility.shows(environment: definition.id, settings: settings)
                    else { return nil }
                    return settings[definition.id].map {
                        SettingText($0, definition: definition)
                    }
                })
        }
        let others = Set(settings.first.keys).union(settings.second.keys)
            .subtracting(definitions.map(\.id))
            .filter { !$0.hasPrefix("_") }
            .sorted()
            .map { key in
                row(
                    SessionFact.title(forKey: key),
                    settings.map { $0[key].map { SettingText($0, definition: nil) } })
            }
        return known + [randomMapRow(settings), versionRow(compared)] + others
    }

    private static func randomMapRow(
        _ settings: AgentPair<[String: SettingValue]>
    ) -> ComparisonRow? {
        let maps = settings.map { $0["_generated_desc"]?.stringValue ?? "" }
        let isCustom = settings.map { $0["custom_map"]?.stringValue?.isEmpty == false }
        guard !maps.isSame, !maps.first.isEmpty, !maps.second.isEmpty,
            !isCustom.first, !isCustom.second
        else { return nil }
        return ComparisonRow(
            title: "Random map",
            values: AgentPair(
                ComparisonValue(text: "One map"), ComparisonValue(text: "Another map")))
    }

    private static func versionRow(_ compared: AgentPair<ComparedSettings>) -> ComparisonRow? {
        let versions = compared.map(\.environmentVersion)
        guard !versions.isSame else { return nil }
        return ComparisonRow(
            title: "Version",
            values: versions.map { version in
                version.map { ComparisonValue(text: $0.formatted()) } ?? .missing("Not recorded")
            })
    }
}
