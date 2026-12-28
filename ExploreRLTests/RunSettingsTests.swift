import Foundation
import Testing
@testable import ExploreRL

struct RunSettingsModelTests {
    @Test(arguments: AlgorithmType.allCases)
    func testTopics_coverEverySettingExactlyOnce(algorithm: AlgorithmType) {
        let ids = HyperparameterConfig.definitions(for: algorithm).map(\.id)
        let placed = RunSettingTopic.topics(for: algorithm).flatMap(\.settingIDs)
        #expect(Set(placed).count == placed.count)
        #expect(Set(ids).subtracting(placed).isEmpty)
    }

    @Test(arguments: AlgorithmType.allCases)
    func testControls_roundTripEveryNumber(algorithm: AlgorithmType) {
        var config = TrainingConfig()
        config.algorithm = algorithm
        for definition in HyperparameterConfig.definitions(for: algorithm) {
            let control = RunSettingControl(definition, config: config)
            guard case .number(let format) = control.kind, let range = format.sliderRange else {
                continue
            }
            for position in [0, 0.25, 0.5, 0.75, 1] {
                let value = format.limited(format.scale.value(at: position, in: range))
                #expect(range.contains(value), "\(definition.id)")
                if format.isWhole { #expect(value == value.rounded(), "\(definition.id)") }
            }
        }
    }

    @Test
    func testScale_whenLogarithmic_landsOnTidyValues() {
        let range = 1e-6...1e-2
        let value = SettingScale.logarithmic.value(at: 0.62, in: range)
        #expect(value == value.rounded(toSignificantDigits: 2))
        #expect(SettingScale.logarithmic.position(of: 1e-4, in: range) == 0.5)
        #expect(SettingScale.doubling.value(at: 0.4, in: 16...512) == 64)
        #expect(SettingScale.linear(step: 0.05).value(at: 0.3, in: 0.01...1) == 0.3)
    }

    @Test
    func testNumberStyle_readsBackWhatItShows() {
        let styles: [(SettingNumberStyle, Double)] = [
            (.plain, 0.00063), (.plain, 1_000_000), (.plain, 1e-8), (.percent, 0.05),
            (.shareOfRun(steps: 100_000), 0.3),
        ]
        for (style, value) in styles {
            #expect(style.value(of: style.entryText(value)) == value)
            #expect(style.value(of: style.text(value)) == value)
        }
        for text in ["fast", "1^-4", "1-4", "1/10000", "0..1", "1 e-4", "-", ""] {
            #expect(SettingNumberStyle.plain.value(of: text) == nil, "\(text)")
        }
        #expect(SettingNumberStyle.plain.value(of: "1e-4") == 0.0001)
        #expect(SettingNumberStyle.plain.value(of: "-3") == -3)
        #expect(SettingNumberStyle.plain.text(1_234_567) == 1_234_567.formatted())
    }

    @Test
    func testNumberStyle_showsSmallNumbersBothWays() {
        let plain = SettingNumberStyle.plain
        #expect(plain.alternateText(for: plain.text(0.001)) == "1e-3")
        #expect(plain.alternateText(for: plain.text(0.00063)) == "6\(point)3e-4")
        #expect(plain.alternateText(for: "1e-3") == plain.text(0.001))
        #expect(plain.alternateText(for: "2.5E-4") == plain.text(0.00025))
        #expect(plain.value(of: "2\(point)5e-4") == 0.00025)
        #expect(plain.text(1e-8) == "1e-8")
        for text in ["0", "1", plain.text(0.99), "1e-8", "1e-", "e", ""] {
            #expect(plain.alternateText(for: text) == nil, "\(text)")
        }
        #expect(SettingNumberStyle.percent.alternateText(for: "0") == nil)
        #expect(SettingNumberStyle.percent.alternateText(for: "1") == nil)
    }

    private var point: String { Locale.current.decimalSeparator ?? "." }

    @Test
    func testLengthScale_coversShortLongAndPausedRuns() {
        let usual = TrainingLengthScale(steps: 100_000, trained: 0)
        #expect(usual.lower == 10_000 && usual.upper == 1_000_000)
        #expect(usual.position(of: 100_000) == 0.5)
        #expect(TrainingLengthScale(steps: 500, trained: 0).contains(500))
        #expect(TrainingLengthScale(steps: 4_000_000, trained: 0).upper == 10_000_000)
        let paused = TrainingLengthScale(steps: 150_000, trained: 62_400)
        #expect(paused.steps(at: 0) == 62_400)
    }

    @Test
    func testShortestDuration_isTheTimeTheLiveViewNeeds() {
        var config = TrainingConfig()
        config.totalTimesteps = 100_000
        config.renderFPS = 60
        #expect(config.shortestDuration(from: 40_000) == 1_000)
        config.renderFPS = 0
        #expect(config.shortestDuration(from: 0) == nil)
        config.renderFPS = 60
        config.renderDuringTraining = false
        #expect(config.shortestDuration(from: 0) == nil)
    }

    @Test
    func testValidation_catchesBadText() {
        #expect(SettingValidation.message(for: "netArch", text: "64, 64") == nil)
        #expect(SettingValidation.message(for: "netArch", text: "64, x") != nil)
        #expect(SettingValidation.message(for: "seed", text: "") == nil)
        #expect(SettingValidation.message(for: "seed", text: "-3") != nil)
        #expect(SettingValidation.message(for: "custom_map", text: "SFFF,FHFG") == nil)
        #expect(SettingValidation.message(for: "custom_map", text: "SFF,FHFG") != nil)
    }

    @Test
    func testExplorationCurve_endsWhereTheSettingSays() throws {
        var config = TrainingConfig()
        config.algorithm = .dqn
        config.totalTimesteps = 100_000
        config.dqn.explorationFraction = 0.3
        config.dqn.explorationFinalEps = 0.1
        let curve = try #require(SettingCurve.exploration(for: config))
        #expect(curve.points[1].position == 30_000)
        #expect(curve.points.last?.value == 0.1)
    }
}

@MainActor
@Suite(.serialized)
struct RunSettingsViewModelTests {
    @Test
    func testEdit_beforeARun_savesTheConfigAndHoldsTheRun() {
        let train = TrainViewModel()
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        model.setNumber(0.002, for: .hyperparameter("learningRate"))
        #expect(model.isChanged(.hyperparameter("learningRate")))
        #expect(train.trainingConfig(for: "CartPole") == model.config)
        #expect(train.unappliedSettingsEnvs.contains("CartPole"))
        #expect(model.changeCount == 0)
        model.restore(.topic(.learningRate))
        #expect(!model.isChanged(.hyperparameter("learningRate")))
        model.close()
    }

    @Test
    func testSeeds_staySeparate() {
        let train = TrainViewModel()
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        #expect(model.seedSummary == "Random")
        model.sheet = .seeds
        model.setText("7", for: .runSeed)
        #expect(train.trainingConfig(for: "CartPole").seed == "7")
        #expect(train.settings(for: "CartPole")["seed"] == .string(""))
        model.setText("42", for: .environment("seed"))
        #expect(train.settings(for: "CartPole")["seed"] == .string("42"))
        #expect(train.trainingConfig(for: "CartPole").seed == "7")
        #expect(model.seedSummary == "7 and 42")
        model.close()
    }

    @Test
    func testInvalidText_blocksTheRunAndKeepsTheLastGoodValue() {
        let train = TrainViewModel()
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        model.sheet = .seeds
        model.setText("7", for: .runSeed)
        model.setText("7a", for: .runSeed)
        #expect(train.invalidSettingsEnvs.contains("CartPole"))
        #expect(train.trainingConfig(for: "CartPole").seed == "7")
        model.sheet = nil
        #expect(!train.invalidSettingsEnvs.contains("CartPole"))
        #expect(model.text(for: .runSeed) == "7")
        model.close()
    }

    @Test
    func testPausedRun_countsChangesAndDiscardsThem() {
        let train = TrainViewModel()
        train.updateTrainingState(for: "CartPole") { $0.currentTimestep = 5_000 }
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        let original = model.config
        #expect(!model.isEditable(.runSeed))
        #expect(!model.isEditable(.hyperparameter("netArch")))
        #expect(model.fixedTopics.contains(.network))
        model.setText("9", for: .runSeed)
        #expect(model.config == original)
        model.setTotalSteps(1)
        #expect(model.config.totalTimesteps == 5_000)
        model.setNumber(0.002, for: .hyperparameter("learningRate"))
        #expect(model.changeCount == 2)
        #expect(train.trainingConfig(for: "CartPole") == original)
        #expect(train.unappliedSettingsEnvs.contains("CartPole"))
        model.discardChanges()
        #expect(model.config == original)
        #expect(!train.unappliedSettingsEnvs.contains("CartPole"))
        model.close()
    }

    @Test
    func testLiveView_onAPausedRun_appliesAtOnceAndKeepsOtherChanges() {
        let train = TrainViewModel()
        train.updateTrainingState(for: "CartPole") { $0.currentTimestep = 5_000 }
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        model.editLiveView { $0.renderDuringTraining = false }
        #expect(!train.trainingConfig(for: "CartPole").renderDuringTraining)
        #expect(model.changeCount == 0)
        #expect(!train.unappliedSettingsEnvs.contains("CartPole"))
        model.setNumber(0.002, for: .hyperparameter("learningRate"))
        model.editLiveView { $0.renderFPS = 0 }
        #expect(train.trainingConfig(for: "CartPole").renderFPS == 0)
        #expect(model.changeCount == 1)
        model.discardChanges()
        #expect(model.config.renderFPS == 0 && !model.config.renderDuringTraining)
        model.close()
    }

    @Test
    func testLiveViewSpeed_offersTheCurrentSpeedToo() {
        #expect(LiveViewSpeed.choices(including: 60) == [10, 30, 60, 120, 0])
        #expect(LiveViewSpeed.choices(including: 45) == [10, 30, 45, 60, 120, 0])
        #expect(LiveViewSpeed.title(0) == "Unlimited")
    }

    @Test
    func testSelectAlgorithm_bringsItsOwnDefaults() {
        let train = TrainViewModel()
        let model = RunSettingsViewModel(environmentID: "CartPole", train: train)
        model.selectAlgorithm(.ppo)
        #expect(model.config.totalTimesteps == 100_000)
        #expect(model.config.ppo == EnvironmentDefaults.config(for: "CartPole").ppo)
        model.resetToDefaults()
        #expect(model.config == EnvironmentDefaults.config(for: "CartPole"))
        model.close()
    }
}

@MainActor
struct StageChartsTests {
    @Test
    func testStageContent_whenRunHasNoResults_keepsThePicture() {
        let viewModel = TrainViewModel()
        for isRendering in [true, false] {
            viewModel.updateTrainingConfig(for: "CartPole") { $0.renderDuringTraining = isRendering }
            for besideSettings in [true, false] {
                #expect(
                    viewModel.stageContent(for: "CartPole", besideSettings: besideSettings)
                        == .picture)
            }
        }
    }

    @Test
    func testStageContent_whenLiveViewIsOff_showsTheCharts() {
        let viewModel = TrainViewModel()
        viewModel.updateTrainingConfig(for: "CartPole") { $0.renderDuringTraining = false }
        viewModel.updateTrainingState(for: "CartPole") { $0.rewardHistory = [1, 2] }
        for besideSettings in [true, false] {
            #expect(
                viewModel.stageContent(for: "CartPole", besideSettings: besideSettings) == .charts)
        }
    }

    @Test
    func testStageContent_whenSettingsHideTheChartsPanel_showsBoth() {
        let viewModel = TrainViewModel()
        viewModel.updateTrainingConfig(for: "CartPole") { $0.renderDuringTraining = true }
        viewModel.updateTrainingState(for: "CartPole") { $0.rewardHistory = [1, 2] }
        #expect(viewModel.stageContent(for: "CartPole", besideSettings: true) == .pictureAndCharts)
        #expect(viewModel.stageContent(for: "CartPole", besideSettings: false) == .picture)
    }
}
