import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

struct DQNUpgradeSettingsTests {
    @Test
    func testDecode_whenSavedBeforeTheUpgrades_keepsThemOff() throws {
        let config = EnvironmentDefaults.config(for: "Snake")
        var json = try #require(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(config)) as? [String: Any])
        var dqn = try #require(json["dqn"] as? [String: Any])
        for key in ["doubleQ", "targetSteps", "prioritizedReplay", "dueling"] {
            #expect(dqn.removeValue(forKey: key) != nil)
        }
        json["dqn"] = dqn
        let restored = try JSONDecoder().decode(
            TrainingConfig.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(restored.dqn.upgradeNames.isEmpty)
        #expect(restored.dqn.targetSteps == 1)
        #expect(restored.dqn.netArch == config.dqn.netArch)
        #expect(restored.dqn.learningRate == config.dqn.learningRate)
    }

    @Test
    func testDecode_whenUpgradesAreOn_restoresThem() throws {
        var settings = DQNHyperparameters()
        settings.doubleQ = true
        settings.targetSteps = 3
        settings.prioritizedReplay = true
        settings.dueling = true
        let restored = try JSONDecoder().decode(
            DQNHyperparameters.self, from: JSONEncoder().encode(settings))
        #expect(restored == settings)
    }

    @Test(arguments: [
        ("Snake", ["Double DQN"]), ("FlappyBird", ["Double DQN"]), ("LunarLander", ["3 steps"]),
        ("2048", ["3 steps"]), ("CartPole", []), ("MountainCar", []), ("Acrobot", []),
        ("Minesweeper", []), ("FallingBlocks", []), ("CarRacingDiscrete", []),
    ])
    func testDefaults_turnOnOnlyWhatHelps(environmentID: String, upgrades: [String]) {
        #expect(EnvironmentDefaults.config(for: environmentID).dqn.upgradeNames == upgrades)
    }

    @Test
    func testRewardSteps_doNotChangePPORolloutSteps() {
        var config = TrainingConfig()
        config.algorithm = .dqn
        let rollout = config.ppo.nSteps
        HyperparameterAccessor.setInt(id: "targetSteps", value: 0, on: &config)
        #expect(config.dqn.targetSteps == 1)
        HyperparameterAccessor.setInt(id: "targetSteps", value: 5, on: &config)
        #expect(config.dqn.targetSteps == 5)
        #expect(config.ppo.nSteps == rollout)
        #expect(RunSettingTopic.topics(for: .dqn).contains(.upgrades))
        #expect(!RunSettingTopic.topics(for: .ppo).contains(.upgrades))
    }

    @Test
    func testSummary_namesWhatIsOn() {
        var config = TrainingConfig()
        config.algorithm = .dqn
        #expect(RunSettingTopic.upgrades.summary(for: config) == "Off")
        config.dqn.doubleQ = true
        #expect(RunSettingTopic.upgrades.summary(for: config) == "Double DQN")
        config.dqn.targetSteps = 3
        #expect(RunSettingTopic.upgrades.summary(for: config) == "Double DQN, 3 steps")
        config.dqn.dueling = true
        #expect(RunSettingTopic.upgrades.summary(for: config) == "3 on")
    }
}

@MainActor
@Suite(.serialized)
struct DQNUpgradeTrainingTests {
    private let id = "Snake"

    @Test
    func testTraining_withEveryUpgrade_savesLoadsAndContinues() async throws {
        let vm = await trainedModel {
            $0.dqn.doubleQ = true
            $0.dqn.targetSteps = 3
            $0.dqn.prioritizedReplay = true
            $0.dqn.dueling = true
        }
        let agent = try #require(vm.dqnAlgorithms[id])
        #expect(agent.config.doubleQ)
        #expect(agent.config.nSteps == 3)
        #expect(agent.config.prioritizedReplay != nil)
        #expect(agent.policyConfig.dueling)

        let snapshot = try await vm.makeSnapshot(for: id)
        defer { SessionStorage.shared.discard(snapshot) }
        let saved = try SessionStorage.shared.saveSnapshot(snapshot, name: "DQN upgrades fixture")
        defer { try? SessionStorage.shared.delete(sessionID: saved.id) }
        let restored = TrainViewModel()
        try await restored.loadSession(saved)
        #expect(restored.trainingConfig(for: id).dqn == vm.trainingConfig(for: id).dqn)
        #expect(restored.dqnAlgorithms[id]?.policyConfig.dueling == true)
        try restored.extendTraining(for: id, additionalTimesteps: 32)
        await restored.trainingTasks[id]?.value
        #expect(restored.trainingState(for: id).status == .completed)
        #expect(restored.trainingState(for: id).currentTimestep == 96)
    }

    @Test
    func testPausedRun_canTurnOnUpgradesButNotDueling() async throws {
        let vm = await trainedModel {
            $0.dqn.doubleQ = false
            $0.dqn.targetSteps = 1
            $0.dqn.prioritizedReplay = false
            $0.dqn.dueling = false
        }
        var config = vm.trainingConfig(for: id)
        config.dqn.doubleQ = true
        config.dqn.targetSteps = 3
        config.dqn.prioritizedReplay = true
        try await vm.applyContinuationConfig(config, for: id)
        let agent = try #require(vm.dqnAlgorithms[id])
        #expect(agent.config.doubleQ && agent.config.nSteps == 3)
        #expect(agent.config.prioritizedReplay != nil)
        try vm.extendTraining(for: id, additionalTimesteps: 32)
        await vm.trainingTasks[id]?.value
        #expect(vm.trainingState(for: id).status == .completed)
        #expect(vm.trainingState(for: id).currentTimestep == 96)

        config = vm.trainingConfig(for: id)
        config.dqn.dueling = true
        await #expect(throws: TrainError.self) {
            try await vm.applyContinuationConfig(config, for: id)
        }
    }

    private func trainedModel(_ adjust: (inout TrainingConfig) -> Void) async -> TrainViewModel {
        let vm = TrainViewModel()
        vm.updateTrainingConfig(for: id) {
            $0.totalTimesteps = 64
            $0.renderDuringTraining = false
            $0.dqn.bufferSize = 256
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 8
            $0.dqn.netArch = [8]
            adjust(&$0)
        }
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        await vm.trainingTasks[id]?.value
        #expect(vm.trainingState(for: id).status == .completed)
        return vm
    }
}
