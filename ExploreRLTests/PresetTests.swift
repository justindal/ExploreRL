import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

@MainActor
struct EnvironmentPresetTests {
    private let folder = PresetFolder()

    @Test func testSave_whenReadAgain_keepsEverySetting() throws {
        let preset = PresetFolder.preset()
        try folder.storage.save(preset)
        #expect(folder.storage.presets() == [preset])
    }

    @Test func testPreset_leavesOutHowARunIsShown() {
        var config = TrainingConfig()
        config.renderDuringTraining.toggle()
        config.renderFPS = 10
        config.seed = "7"
        let preset = EnvironmentPreset(
            name: "Mine", environmentID: "FrozenLake", config: config,
            settings: ["_generated_desc": .string("SFFG"), "is_slippery": .bool(false)])
        #expect(preset.config.renderFPS == TrainingConfig().renderFPS)
        #expect(preset.config.renderDuringTraining == TrainingConfig().renderDuringTraining)
        #expect(preset.config.seed == "7")
        #expect(preset.settings == ["is_slippery": .bool(false)])
    }

    @Test func testBuiltIn_startsWithTheDefaultsAndMatchesThem() async throws {
        for id in await Gymnazo.registry().keys {
            let defaults = try #require(EnvironmentPreset.builtIn(for: id).first)
            let run = TrainViewModel()
            let settings = RunSettingsViewModel(environmentID: id, train: run)
            #expect(defaults.matches(settings.compared), "\(id)")
            #expect(defaults.limited().matches(settings.compared), "\(id)")
        }
        #expect(EnvironmentPreset.builtIn(for: MetroRunnerSettings.id).count == 2)
    }

    @Test func testDefaults_useAnAlgorithmThatCanTrainThere() async throws {
        for id in await Array(Gymnazo.registry().values).withoutVersionAliases.map(\.id) {
            let contract = try await EnvValueContract.load(id: id, options: EnvOptions())
            #expect(
                contract.algorithms.contains(EnvironmentDefaults.config(for: id).algorithm),
                "\(id)")
        }
    }

    @Test func testMatches_whenOneSettingDiffers_isFalse() {
        let preset = PresetFolder.preset()
        var config = preset.config
        config.dqn.gamma = 0.5
        let changed = ComparedSettings(
            environmentID: preset.environmentID, config: config, environment: preset.settings)
        #expect(!preset.matches(changed))
        #expect(preset.matches(ComparedSettings(preset)))
    }

    @Test func testLimited_whenValuesAreOutOfRange_bringsThemBack() throws {
        var config = PresetFolder.preset().config
        config.totalTimesteps = -5
        config.seed = "not a seed"
        config.dqn.gamma = 5
        config.earlyStopping.stopsAfterTime = true
        config.earlyStopping.minutes = -4
        let preset = EnvironmentPreset(
            name: "Odd", environmentID: "CartPole", config: config,
            settings: ["seed": .int(3), "unknown": .bool(true)])
        let limited = preset.limited()
        #expect(limited.config.totalTimesteps == 1)
        #expect(limited.config.seed == EnvironmentDefaults.config(for: "CartPole").seed)
        #expect(limited.config.dqn.gamma == 1)
        #expect(limited.config.earlyStopping.stopsAfterTime)
        #expect(limited.config.earlyStopping.minutes == 1)
        #expect(limited.settings["unknown"] == nil)
        #expect(limited.settings["seed"] == EnvSettingsConfig.defaults(for: "CartPole")["seed"])
    }

    @Test func testBaselines_startWithTheDefaultsOfTheSameAlgorithm() {
        let preset = PresetFolder.preset()
        let other = EnvironmentPreset(
            name: "Other", environmentID: "CartPole", config: TrainingConfig(), settings: [:])
        let choices = EnvironmentPreset.builtIn(for: "CartPole") + [preset, other]
        let options = PresetBaseline.options(for: preset, among: choices, current: nil)
        #expect(options.map(\.name) == ["DQN defaults", "Other"])
        let withRun = PresetBaseline.options(
            for: preset, among: choices, current: ComparedSettings(other))
        #expect(withRun.map(\.name) == ["DQN defaults", "Current settings", "Other"])
        let own = PresetBaseline.options(
            for: preset, among: choices, current: ComparedSettings(preset))
        #expect(own.map(\.name) == ["DQN defaults", "Other"])
    }
}

@MainActor
struct PresetsViewModelTests {
    private let folder = PresetFolder()

    @Test func testImport_ofAnExportedPreset_keepsItsSettings() async throws {
        let other = PresetFolder()
        let preset = PresetFolder.preset()
        let presets = PresetsViewModel(storage: folder.storage)
        let imported = try await presets.importPreset(from: other.storage.export(preset))
        #expect(imported.id == preset.id && imported.name == preset.name)
        #expect(imported.matches(ComparedSettings(preset)))
        #expect(folder.storage.presets().map(\.id) == [preset.id])
    }

    @Test func testImport_whenItIsAlreadyThere_addsACopy() async throws {
        let preset = PresetFolder.preset()
        let presets = PresetsViewModel(storage: folder.storage)
        try presets.save(preset)
        let copy = try await presets.importPreset(from: folder.storage.export(preset))
        #expect(copy.id != preset.id && copy.name != preset.name)
        #expect(presets.presets.count == 2)
    }

    @Test func testImport_ofAFileThatCannotBeUsed_saysWhy() async throws {
        let presets = PresetsViewModel(storage: folder.storage)
        let damaged = try folder.file(Data("{}".utf8))
        await #expect(throws: PresetError.damaged) { try await presets.importPreset(from: damaged) }
        let newer = try folder.file(Data(#"{"formatVersion": 99}"#.utf8))
        await #expect(throws: PresetError.newerVersion) {
            try await presets.importPreset(from: newer)
        }
        let unknown = EnvironmentPreset(
            name: "Moon", environmentID: "Moon", config: TrainingConfig(), settings: [:])
        let file = try folder.storage.export(unknown)
        await #expect(throws: PresetError.unknownEnvironment) {
            try await presets.importPreset(from: file)
        }
        #expect(presets.presets.isEmpty)
    }

    @Test func testRenameAndDelete_changeTheSavedPreset() throws {
        let preset = PresetFolder.preset()
        let presets = PresetsViewModel(storage: folder.storage)
        try presets.save(preset)
        try presets.rename(preset, to: "  Faster ")
        #expect(PresetsViewModel(storage: folder.storage).presets.map(\.name) == ["Faster"])
        try presets.delete(preset)
        #expect(presets.presets.isEmpty && folder.storage.presets().isEmpty)
    }

    @Test func testMatch_whenTheRunUsesASavedPreset_findsIt() throws {
        let preset = PresetFolder.preset()
        let presets = PresetsViewModel(storage: folder.storage)
        try presets.save(preset)
        #expect(presets.match(for: ComparedSettings(preset))?.id == preset.id)
        let defaults = EnvironmentPreset.defaults(for: "CartPole")
        #expect(presets.match(for: ComparedSettings(defaults))?.name == "Defaults")
    }
}

@MainActor
@Suite(.serialized)
struct RunWithPresetTests {
    @Test func testUse_onANewRun_appliesThePresetAndKeepsLiveView() {
        let train = TrainViewModel()
        train.updateTrainingConfig(for: "CartPole") { $0.renderFPS = 10 }
        let preset = PresetFolder.preset()
        let run = RunSettingsViewModel(environmentID: "CartPole", train: train)
        run.use(preset)
        #expect(preset.matches(run.compared))
        #expect(train.trainingConfig(for: "CartPole").dqn == preset.config.dqn)
        #expect(train.trainingConfig(for: "CartPole").renderFPS == 10)
        #expect(train.settings(for: "CartPole")["seed"] == .string("7"))
        run.close()
    }

    @Test func testUse_whenTheRunHasProgress_changesNothing() {
        let train = TrainViewModel()
        train.updateTrainingState(for: "CartPole") { $0.currentTimestep = 5_000 }
        let run = RunSettingsViewModel(environmentID: "CartPole", train: train)
        let config = run.config
        run.use(PresetFolder.preset())
        #expect(run.config == config && !run.canUse(PresetFolder.preset()))
        run.close()
    }

    @Test func testDraft_whenEdited_changesNoRun() async {
        let preset = PresetFolder.preset()
        let draft = RunSettingsViewModel(draft: preset)
        await draft.loadDraft()
        #expect(draft.availableAlgorithms.contains(.ppo))
        #expect(!draft.availableAlgorithms.contains(.sac))
        draft.setTotalSteps(70_000)
        draft.setNumber(0.002, for: .hyperparameter("learningRate"))
        draft.editEarlyStopping { $0.stopsAtGoal = true }
        #expect(draft.config.totalTimesteps == 70_000)
        #expect(draft.config.earlyStopping.stopsAtGoal && draft.environmentGoal != nil)
        #expect(!preset.matches(draft.compared))
        #expect(draft.train.trainingConfigs.isEmpty)
        #expect(draft.train.unappliedSettingsEnvs.isEmpty)
    }

    @Test func testStartOver_clearsTheRunAndUsesThePreset() async throws {
        let train = TrainViewModel()
        train.updateTrainingState(for: "CartPole") { $0.currentTimestep = 5_000 }
        #expect(train.hasRun(for: "CartPole"))
        let preset = PresetFolder.preset()
        try await train.startOver(with: preset)
        #expect(!train.hasRun(for: "CartPole"))
        let run = RunSettingsViewModel(environmentID: "CartPole", train: train)
        #expect(preset.matches(run.compared))
        run.close()
    }
}

private final class PresetFolder {
    let storage: PresetStorage

    init() {
        storage = PresetStorage(
            directory: FileManager.default.temporaryDirectory
                .appending(path: "PresetTests-\(UUID().uuidString)", directoryHint: .isDirectory))
    }

    deinit {
        try? FileManager.default.removeItem(at: storage.directory)
    }

    static func preset() -> EnvironmentPreset {
        var config = EnvironmentDefaults.config(for: "CartPole")
        config.algorithm = .dqn
        config.totalTimesteps = 80_000
        config.dqn.gamma = 0.9
        return EnvironmentPreset(
            name: "Short sighted", environmentID: "CartPole", config: config,
            settings: EnvSettingsConfig.defaults(for: "CartPole")
                .merging(["seed": .string("7")]) { $1 },
            modifiedAt: Date(timeIntervalSince1970: 1_797_000_000))
    }

    func file(_ data: Data) throws -> URL {
        try FileManager.default.createDirectory(
            at: storage.directory, withIntermediateDirectories: true)
        let url = storage.directory.appending(path: "\(UUID().uuidString).json")
        try data.write(to: url)
        return url
    }
}
