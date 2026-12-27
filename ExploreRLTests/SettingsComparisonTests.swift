import Foundation
import Testing

@testable import ExploreRL

@MainActor
struct SettingsComparisonTests {
    @Test(arguments: AlgorithmType.allCases)
    func testIdenticalSettings_showNothing(algorithm: AlgorithmType) {
        let first = agent(algorithm)
        let second = agent(algorithm)
        let settings = SettingsComparison(AgentPair(first, second))
        #expect(settings.isIdentical && settings.groups.isEmpty)
    }

    @Test(arguments: AlgorithmType.allCases)
    func testEverySetting_showsUpWhenItDiffers(algorithm: AlgorithmType) throws {
        for definition in HyperparameterConfig.definitions(for: algorithm) {
            if case .string(_, .some(let options)) = definition.type, options.count < 2 { continue }
            var first = agent(algorithm, environment: "CarRacing")
            HyperparameterVisibilityFixture.reveal(definition.id, on: &first.trainingConfig)
            var second = first
            let old = HyperparameterAccessor(config: first.trainingConfig).value(for: definition)
            let new = Self.changed(old, definition)
            HyperparameterAccessor.set(new, id: definition.id, on: &second.trainingConfig)
            #expect(
                HyperparameterAccessor(config: second.trainingConfig).value(for: definition) != old,
                "\(definition.id) didn't change")

            let rows = SettingsComparison(AgentPair(first, second)).groups.flatMap(\.rows)
            let titles =
                [first, second].map {
                    RunSettingTitles.title(for: definition, config: $0.trainingConfig)
                } + [RunSettingTitles.title(for: definition)]
            let row = rows.first { titles.contains($0.title) }
            #expect(row != nil, "\(definition.id) is missing")
            #expect(row?.values.isSame == false, "\(definition.id) looks the same")
        }
    }

    @Test func testDefinitions_coverEveryStoredHyperparameter() {
        let config = TrainingConfig()
        let stored: [(AlgorithmType, Any)] = [
            (.qLearning, config.tabular), (.dqn, config.dqn), (.ppo, config.ppo),
            (.sac, config.sac), (.td3, config.td3),
        ]
        for (algorithm, values) in stored {
            let names = Set(Mirror(reflecting: values).children.compactMap(\.label))
            let compared = Set(
                RunSettingTopic.topics(for: algorithm).flatMap(\.settingIDs))
            #expect(names.subtracting(compared).isEmpty, "\(algorithm.rawValue)")
            #expect(
                names.subtracting(HyperparameterConfig.definitions(for: algorithm).map(\.id))
                    .isEmpty, "\(algorithm.rawValue)")
        }
    }

    @Test func testStoredConfig_hasNoUncomparedField() {
        let compared: Set = [
            "algorithm", "totalTimesteps", "earlyStopping", "seed", "tabular", "dqn", "ppo", "sac",
            "td3",
        ]
        let withoutEffect: Set = [
            "evalFrequency", "evalEpisodes", "renderDuringTraining", "renderFPS", "checkpoints",
        ]
        let names = Set(Mirror(reflecting: TrainingConfig()).children.compactMap(\.label))
        #expect(names == compared.union(withoutEffect))
    }

    @Test func testRunLengthAndSeed_showUp() {
        var second = agent(.dqn)
        second.trainingConfig.totalTimesteps = 80_000
        second.trainingConfig.seed = " 42 "
        let settings = SettingsComparison(AgentPair(agent(.dqn), second))
        #expect(settings.groups.map(\.title) == ["Run"])
        #expect(
            settings.groups.first?.rows == [
                row("Training steps", 50_000.formatted(), 80_000.formatted()),
                row("Run seed", "Random", "42"),
            ])
    }

    @Test func testNetworkSize_isReadable() {
        var second = agent(.dqn)
        second.trainingConfig.dqn.netArch = [256, 128, 64]
        let settings = SettingsComparison(AgentPair(agent(.dqn), second))
        #expect(settings.groups.map(\.title) == ["Network"])
        #expect(settings.groups.first?.rows == [row("Layers", "64 × 64", "256 × 128 × 64")])
    }

    @Test func testActivation_showsUpEvenWhenTheAppOffersOnlyOne() {
        var second = agent(.dqn)
        second.trainingConfig.dqn.activation = "tanh"
        #expect(
            SettingsComparison(AgentPair(agent(.dqn), second)).groups.flatMap(\.rows)
                == [row("Activation", "ReLU", "Tanh")])
        second = agent(.sac)
        second.trainingConfig.sac.activation = "tanh"
        second.trainingConfig.sac.criticActivation = "tanh"
        #expect(
            SettingsComparison(AgentPair(agent(.sac), second)).groups.flatMap(\.rows).map(\.title)
                == ["Activation", "Critic activation"])
    }

    @Test func testSettingUsedByOneAgent_isMarkedForTheOther() throws {
        var second = agent(.ppo)
        second.trainingConfig.ppo.targetKLEnabled = true
        let rows = SettingsComparison(AgentPair(agent(.ppo), second)).groups.flatMap(\.rows)
        let limit = try #require(rows.first { $0.title == "Stop at divergence" })
        #expect(limit.values.first == .missing("Not used"))
        #expect(!limit.values.second.isMissing)
    }

    @Test func testSettingWithoutEffect_isLeftOut() {
        var second = agent(.ppo)
        second.trainingConfig.ppo.targetKL = 0.5
        second.trainingConfig.dqn.gamma = 0.5
        second.trainingConfig.renderFPS = 5
        #expect(SettingsComparison(AgentPair(agent(.ppo), second)).isIdentical)
    }

    @Test func testCloseValues_neverLookTheSame() throws {
        var second = agent(.dqn)
        second.trainingConfig.dqn.gamma = 0.990_000_1
        let settings = SettingsComparison(AgentPair(agent(.dqn), second))
        let row = try #require(settings.groups.first?.rows.first)
        #expect(!row.values.isSame)
    }

    @Test func testDifferentAlgorithms_listTheirOwnSettings() throws {
        var second = agent(.ppo)
        second.trainingConfig.totalTimesteps = 80_000
        let settings = SettingsComparison(AgentPair(agent(.dqn), second))
        #expect(!settings.isIdentical)
        #expect(settings.groups.map(\.title) == ["Run"])
        #expect(
            settings.groups.first?.rows.first == row("Algorithm", "DQN", "PPO"))

        let own = try #require(settings.ownTopics)
        #expect(own.first.map(\.title) == RunSettingTopic.topics(for: .dqn).map(\.title))
        #expect(own.second.map(\.title) == RunSettingTopic.topics(for: .ppo).map(\.title))
        #expect(own.first.contains { $0.title == "Replay buffer" })
        #expect(!own.second.contains { $0.title == "Replay buffer" })
        for topic in own.first + own.second {
            #expect(!topic.facts.isEmpty, "\(topic.title)")
            #expect(Set(topic.facts.map(\.id)).count == topic.facts.count, "\(topic.title)")
        }
    }

    @Test func testRowTitles_areUniqueInEachGroup() {
        for algorithm in AlgorithmType.allCases {
            var first = agent(algorithm, environment: "CarRacing")
            for definition in HyperparameterConfig.definitions(for: algorithm) {
                HyperparameterVisibilityFixture.reveal(definition.id, on: &first.trainingConfig)
            }
            var second = first
            for definition in HyperparameterConfig.definitions(for: algorithm) {
                guard case .bool = definition.type else {
                    let old = HyperparameterAccessor(config: first.trainingConfig)
                        .value(for: definition)
                    if case .string(_, .some) = definition.type { continue }
                    HyperparameterAccessor.set(
                        Self.changed(old, definition), id: definition.id,
                        on: &second.trainingConfig)
                    continue
                }
            }
            for group in SettingsComparison(AgentPair(first, second)).groups {
                #expect(Set(group.rows.map(\.id)).count == group.rows.count, "\(group.title)")
            }
        }
    }

    @Test func testEnvironmentSettings_useDefaultsForMissingOnes() {
        var first = agent(.qLearning, environment: "FrozenLake")
        var second = first
        second.envSettings["is_slippery"] = .bool(true)
        #expect(SettingsComparison(AgentPair(first, second)).isIdentical)

        second.envSettings["is_slippery"] = .bool(false)
        second.envSettings["seed"] = .string("3")
        first.envSettings["_internal"] = .string("hidden")
        let settings = SettingsComparison(AgentPair(first, second))
        #expect(settings.groups.map(\.title) == ["Environment"])
        let rows = settings.groups[0].rows
        #expect(rows.map(\.title) == ["Environment seed", "Slippery", "Moves as intended"])
        #expect(rows[0] == row("Environment seed", "Random", "3"))
        #expect(rows[1] == row("Slippery", "On", "Off"))
        #expect(rows[2].values.second == .missing("Not used"))
    }

    @Test func testRandomMapsAndVersions_showUp() {
        var first = agent(.qLearning, environment: "FrozenLake")
        var second = first
        first.envSettings["_generated_desc"] = .string("SFFF,FHFH,FFFH,HFFG")
        second.envSettings["_generated_desc"] = .string("SFHF,FFFH,FHFF,HFFG")
        second.environmentVersion = 3
        let rows = SettingsComparison(AgentPair(first, second)).groups.flatMap(\.rows)
        #expect(rows.map(\.title) == ["Random map", "Version"])
    }

    @Test(arguments: ["Taxi", "LunarLander", "Pendulum", "CarRacing", "Minesweeper", "MetroRunner"])
    func testEveryEnvironmentSetting_showsUpWhenItDiffers(environment: String) {
        for definition in EnvSettingsConfig.settings(for: environment) {
            var first = agent(.ppo, environment: environment)
            first.envSettings["enable_wind"] = .bool(true)
            var second = first
            first.envSettings[definition.id] = definition.defaultValue
            second.envSettings[definition.id] =
                switch definition.defaultValue {
                case .bool(let value): .bool(!value)
                case .int(let value): .int(value + 1)
                case .float(let value): .float(value + 0.01)
                case .string: .string("zero")
                }
            #expect(
                !SettingsComparison(AgentPair(first, second)).isIdentical, "\(definition.id)")
        }
    }

    private func agent(
        _ algorithm: AlgorithmType, environment: String = "CartPole"
    ) -> SavedSession {
        var config = TrainingConfig()
        config.algorithm = algorithm
        config.totalTimesteps = 50_000
        return SavedSession(
            id: UUID(), name: "Agent", environmentID: environment, algorithmType: algorithm,
            trainingConfig: config, results: TrainingResults(), envSettings: [:], savedAt: .now,
            environmentVersion: 1)
    }

    private func row(_ title: String, _ first: String, _ second: String) -> ComparisonRow {
        ComparisonRow(
            title: title,
            values: AgentPair(ComparisonValue(text: first), ComparisonValue(text: second)))
    }

    private static func changed(
        _ value: HyperparameterValue, _ definition: HyperparameterDefinition
    ) -> HyperparameterValue {
        switch value {
        case .number(let value): .number(value > 0.5 ? value * 0.9 : value + 0.01)
        case .float(let value): .float(value > 0.5 ? value * 0.9 : value + 0.01)
        case .whole(let value): .whole(max(1, value) + 1)
        case .flag(let value): .flag(!value)
        case .text(let value):
            if case .string(_, .some(let options)) = definition.type {
                .text(options.first { $0 != value } ?? value)
            } else {
                .text(definition.id == "learningRateMilestones" ? "0.25" : "32,16")
            }
        }
    }
}

enum HyperparameterVisibilityFixture {
    /// Turns on whatever a hyperparameter depends on.
    @MainActor
    static func reveal(_ id: String, on config: inout TrainingConfig) {
        let accessor = { (id: String, value: HyperparameterValue, config: inout TrainingConfig) in
            HyperparameterAccessor.set(value, id: id, on: &config)
        }
        switch id {
        case "learningRateFinal": accessor("learningRateSchedule", .text("linear"), &config)
        case "learningRateDecayRate":
            accessor("learningRateSchedule", .text("exponential"), &config)
        case "learningRateMinValue": accessor("learningRateSchedule", .text("cosine"), &config)
        case "learningRateMilestones", "learningRateGamma":
            accessor("learningRateSchedule", .text("step"), &config)
        case "warmupFraction", "warmupInitialValue":
            accessor("warmupEnabled", .flag(true), &config)
        case "fixedEntCoef": config.sac.autoEntropyTuning = false
        case "autoEntropyInit": config.sac.autoEntropyTuning = true
        case "targetEntropy": config.sac.useTargetEntropy = true
        case "clipRangeVf": config.ppo.clipRangeVfEnabled = true
        case "targetKL": config.ppo.targetKLEnabled = true
        case "criticNetArch": config.sac.useSeparateNetworks = true
        case "useSDEAtWarmup", "sdeSampleFreq", "logStdInit", "fullStd", "clipMean":
            accessor("useSDE", .flag(true), &config)
        case "ouTheta", "ouDt", "ouInitialNoise": config.td3.actionNoiseType = "ou"
        default: break
        }
    }
}
