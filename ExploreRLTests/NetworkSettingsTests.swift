import Foundation
import Testing
@testable import ExploreRL

struct NetworkSettingsModelTests {
    @Test
    func testPreset_matchesOnlyItsOwnLayers() {
        for preset in NetworkPreset.allCases {
            #expect(NetworkPreset(layers: preset.layers) == preset)
        }
        #expect(NetworkPreset(layers: [64]) == nil)
        #expect(NetworkPreset(layers: [256, 128]) == nil)
    }

    @Test
    func testLayerSize_stepsToTheNearestRoundSize() {
        #expect(NetworkLayerSize.next(after: 64) == 128)
        #expect(NetworkLayerSize.next(after: 100) == 128)
        #expect(NetworkLayerSize.previous(before: 100) == 64)
        #expect(NetworkLayerSize.previous(before: 8) == nil)
        #expect(NetworkLayerSize.next(after: 2_048) == nil)
        #expect(NetworkLayerSize.limited(0) == 1)
        #expect(NetworkLayerSize.limited(1e12) == 4_096)
    }

    @Test
    func testShape_growsWithTheLayersAndDescribesItself() {
        let shape = NetworkShape(
            input: .init(count: 4, singular: "input", plural: "inputs"), layers: [64, 256],
            output: .init(count: 1, singular: "move", plural: "moves"))
        #expect(shape.columns.map(\.nodes) == [4, 5, 7, 1])
        #expect(shape.columns.map(\.caption) == ["inputs", "layer 1", "layer 2", "move"])
        #expect(shape.summary == "4 inputs, layers of 64 and 256, 1 move")
    }
}

@MainActor
@Suite(.serialized)
struct NetworkSettingsViewModelTests {
    @Test(arguments: [AlgorithmType.dqn, .ppo])
    func testLayers_changeCountAndSizeAndGoBackToDefault(algorithm: AlgorithmType) {
        let model = model("CartPole", algorithm)
        let original = model.layers(of: .actor)
        #expect(model.networkParts.isEmpty)
        model.setLayers([32], of: .actor)
        model.setLayerCount(3, of: .actor)
        #expect(model.layers(of: .actor) == [32, 32, 32])
        model.setLayerSize(100, at: 1, of: .actor)
        #expect(model.layers(of: .actor) == [32, 100, 32])
        model.setLayerCount(0, of: .actor)
        model.setLayerCount(7, of: .actor)
        model.setLayerSize(8, at: 5, of: .actor)
        #expect(model.layers(of: .actor) == [32, 100, 32])
        #expect(model.train.trainingConfig(for: "CartPole") == model.config)
        let usual = original.map(String.init).joined(separator: " × ")
        #expect(model.restoreTitle(for: .topic(.network)) == "Back to default, \(usual)")
        model.restore(.topic(.network))
        #expect(model.layers(of: .actor) == original)
        model.close()
    }

    @Test
    func testCritics_followTheActorUntilTheyGetTheirOwnLayers() {
        let model = model("Pendulum", .sac)
        model.setLayers([32, 32], of: .actor)
        #expect(model.sharesLayers && !model.canChangeLayers(of: .critics))
        #expect(model.layers(of: .critics) == [32, 32])
        model.setLayers([8], of: .critics)
        #expect(model.layers(of: .critics) == [32, 32])
        model.sharesLayers = false
        #expect(model.config.sac.criticNetArch == [32, 32])
        model.setLayers([128, 128], of: .critics)
        #expect(model.layers(of: .actor) == [32, 32])
        #expect(model.layers(of: .critics) == [128, 128])
        model.sharesLayers = true
        #expect(model.layers(of: .critics) == [32, 32])
        model.close()
    }

    @Test
    func testActivation_showsOnlyWhenThereIsAChoice() {
        #expect(model("CartPole", .ppo).activationField(of: .actor) != nil)
        #expect(model("CartPole", .dqn).activationField(of: .actor) == nil)
        #expect(model("Pendulum", .sac).activationField(of: .critics) == nil)
    }

    @Test
    func testAdvanced_holdsEverySettingTheSheetDoesNotShow() {
        let sac = model("Pendulum", .sac)
        #expect(sac.optimizerColumns.map(\.title) == ["Actor", "Critics", "Entropy"])
        sac.edit { $0.sac.autoEntropyTuning = false }
        #expect(sac.optimizerColumns.map(\.title) == ["Actor", "Critics"])
        for algorithm in [AlgorithmType.dqn, .ppo, .sac, .td3] {
            let environment = algorithm == .dqn ? "CartPole" : "Pendulum"
            let model = model(environment, algorithm)
            let shown = Set(["netArch", "criticNetArch", "activation", "criticActivation",
                "useSeparateNetworks", "nCritics"]
                + model.extraNetworkFields.map(\.settingID)
                + model.optimizerColumns.flatMap { column in
                    OptimizerColumn.Value.allCases.map(column.settingID)
                })
            let all = model.sections(for: .topic(.network)).flatMap(\.fields).map(\.settingID)
            #expect(Set(all).isSubset(of: shown), "\(algorithm)")
        }
    }

    @Test
    func testNetwork_isLockedOnceARunHasStarted() {
        let train = TrainViewModel()
        train.updateTrainingState(for: "CartPole") { $0.currentTimestep = 5_000 }
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        let original = model.config
        #expect(!model.canEditNetwork)
        model.setLayers([8], of: .actor)
        model.setLayerCount(1, of: .actor)
        model.sharesLayers = false
        #expect(model.config == original)
        model.close()
    }

    @Test
    func testLearningRate_showsWhereAScheduleStartsAndEnds() {
        let model = model("CartPole", .dqn)
        let rate = RunSettingField.hyperparameter("learningRate")
        model.setNumber(0.001, for: rate)
        #expect(RunSettingTopic.learningRate.summary(for: model.config) == SettingNumberStyle.plain.text(0.001))
        #expect(model.warning(for: rate) == nil)
        model.edit { $0.dqn.learningRateSchedule = "linear" }
        #expect(RunSettingTopic.learningRate.summary(for: model.config) == "\(SettingNumberStyle.plain.text(0.001)) to 0")
        model.setNumber(1, for: rate)
        #expect(RunSettingTopic.learningRate.summary(for: model.config) == "1 to 0")
        #expect(model.warning(for: rate) != nil)
        for schedule in ["linear", "cosine", "exponential", "step"] {
            model.edit { $0.dqn.learningRateSchedule = schedule }
            let end = model.curve(for: .topic(.learningRate))?.marks.last?.value ?? ""
            #expect(
                RunSettingTopic.learningRate.summary(for: model.config) == "1 to \(end)",
                "\(schedule)")
        }
        model.close()
    }

    private func model(_ environmentID: String, _ algorithm: AlgorithmType) -> RunSettingsViewModel {
        let model = RunSettingsViewModel(environmentID: environmentID, train: TrainViewModel())
        model.selectAlgorithm(algorithm)
        return model
    }
}
