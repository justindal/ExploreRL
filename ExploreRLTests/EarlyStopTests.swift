import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct EarlyStopTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testSettings_ofOldAgents_areOff() throws {
        let data = try JSONEncoder().encode(TrainingConfig())
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["earlyStopping"] = nil
        let old = try JSONSerialization.data(withJSONObject: object)
        let config = try JSONDecoder().decode(TrainingConfig.self, from: old)
        #expect(config == TrainingConfig())
        #expect(!config.earlyStopping.isOn)
        #expect(rule(config.earlyStopping) == nil)
    }

    @Test func testSettings_surviveSaving() throws {
        var config = TrainingConfig()
        config.earlyStopping = EarlyStopSettings(
            stopsAtGoal: true, goal: -110, stopsWithoutProgress: true, patience: 0.1,
            stopsAfterTime: true, minutes: 45)
        let data = try JSONEncoder().encode(config)
        #expect(try JSONDecoder().decode(TrainingConfig.self, from: data) == config)
    }

    @Test func testSummary_namesTheConditions() {
        var settings = EarlyStopSettings()
        #expect(settings.summary(environmentGoal: 475) == "Off")
        settings.stopsAtGoal = true
        #expect(settings.summary(environmentGoal: 475) == "At 475")
        #expect(settings.summary(environmentGoal: nil) == "No goal set")
        settings.goal = 200
        #expect(settings.summary(environmentGoal: 475) == "At 200")
        settings.stopsAfterTime = true
        #expect(settings.summary(environmentGoal: 475) == "2 conditions")
    }

    @Test func testRule_withoutAGoal_waitsForOne() {
        var settings = EarlyStopSettings(stopsAtGoal: true)
        #expect(rule(settings, goal: nil) == nil)
        #expect(rule(settings, goal: 475)?.goal == 475)
        settings.goal = 20
        #expect(rule(settings, goal: nil)?.goal == 20)
    }

    @Test func testMinutes_canBeTyped() {
        #expect(SettingNumberStyle.minutes.value(of: SettingNumberStyle.minutes.text(30)) == 30)
        #expect(SettingNumberStyle.minutes.value(of: "45 min") == 45)
    }

    @Test func testGoal_needsAFullWindow() throws {
        let rule = try #require(rule(EarlyStopSettings(stopsAtGoal: true), goal: 10))
        var run = Run()
        #expect(run.play(99, reward: 10, rule: rule) == nil)
        #expect(run.play(1, reward: 10, rule: rule) == .goal(10))
    }

    @Test func testPatience_countsFromTheBestAverage() throws {
        let rule = try #require(
            rule(EarlyStopSettings(stopsWithoutProgress: true, patience: 0.05)))
        #expect(rule.patience == 500)
        var run = Run()
        #expect(run.play(100, reward: 1, rule: rule) == nil)
        #expect(run.play(80, reward: 2, rule: rule) == nil)
        let best = run.step
        #expect(run.play(49, reward: 0, rule: rule) == nil)
        #expect(run.play(1, reward: 0, rule: rule) == .noProgress(steps: 500))
        #expect(run.step - best == 500)
    }

    @Test func testPatience_afterResuming_goesOnWhereItWas() throws {
        let rule = try #require(
            rule(EarlyStopSettings(stopsWithoutProgress: true, patience: 0.05)))
        var state = TrainingState()
        for episode in 1...150 {
            state.recordEpisode(reward: episode <= 120 ? 0.1 : 0, length: 10, timestep: episode * 10)
        }
        state.currentTimestep = 1_500
        var tracker = EarlyStopTracker(state)
        let episodes = EpisodeTally(state)
        let reason = { (step: Int, tracker: inout EarlyStopTracker) in
            tracker.reason(toStopAt: step, episodes: episodes, trainingSeconds: 0, rule: rule)
        }
        #expect(reason(1_499, &tracker) == nil)
        #expect(reason(1_500, &tracker) == .noProgress(steps: 500))
    }

    @Test func testTime_startsAgainAfterAStop() throws {
        let rule = try #require(rule(EarlyStopSettings(stopsAfterTime: true, minutes: 1)))
        var tracker = EarlyStopTracker(TrainingState())
        let reason = { (seconds: Double, tracker: inout EarlyStopTracker) in
            tracker.reason(
                toStopAt: 10, episodes: EpisodeTally(), trainingSeconds: seconds, rule: rule)
        }
        #expect(reason(59, &tracker) == nil)
        #expect(reason(60, &tracker) == .time(minutes: 1))

        var state = TrainingState()
        state.earlyStop = EarlyStop(reason: .time(minutes: 1), step: 5, trainingSeconds: 60)
        tracker = EarlyStopTracker(state)
        #expect(reason(119, &tracker) == nil)
        #expect(reason(120, &tracker) == .time(minutes: 1))
    }

    @Test func testReachedGoal_isRememberedByLaterStops() {
        var state = TrainingState()
        state.earlyStop = EarlyStop(
            reason: .goal(10), step: 5, trainingSeconds: 1, reachedGoal: 10)
        let next = EarlyStopTracker(state)
            .stop(for: .noProgress(steps: 5), at: 20, trainingSeconds: 2)
        #expect(next.reachedGoal == 10)
    }

    @Test func testRewound_forgetsALaterStop() {
        var state = TrainingState()
        state.currentTimestep = 500
        state.earlyStop = EarlyStop(reason: .goal(10), step: 500, trainingSeconds: 1)
        #expect(state.currentEarlyStop != nil)
        #expect(state.rewound(to: 400).earlyStop == nil)
    }

    @Test(arguments: AlgorithmType.allCases)
    func testTraining_atAGoal_stopsAndCanContinue(algorithm: AlgorithmType) async throws {
        let id = environment(algorithm)
        let vm = viewModel(algorithm)
        vm.changeEarlyStopping(for: id) {
            $0.stopsAtGoal = true
            $0.goal = -100_000
        }
        try await train(vm, id)

        let state = vm.trainingState(for: id)
        let total = vm.trainingConfig(for: id).totalTimesteps
        #expect(state.status == .completed)
        #expect(state.episodeCount == 100)
        #expect(state.currentTimestep < total)
        #expect(state.currentEarlyStop?.reason == .goal(-100_000))
        #expect(vm.isFinished(id) && vm.runHeadline(for: id) == "Stopped early")

        let run = try #require(storage.listing().recentRuns.first)
        #expect(!run.isUnfinished)
        #expect(run.results.currentEarlyStop == state.currentEarlyStop)
        let later = viewModel(algorithm)
        try await later.loadSession(run)
        #expect(later.trainingState(for: id).status == .completed)

        try vm.extendTraining(for: id, additionalTimesteps: 300)
        await finish(vm)
        #expect(vm.trainingState(for: id).status == .completed)
        #expect(vm.trainingState(for: id).currentEarlyStop == nil)
        #expect(vm.trainingState(for: id).currentTimestep >= state.currentTimestep + 300)
    }

    @Test func testTraining_byDefault_runsToTheEnd() async throws {
        let vm = viewModel(.qLearning, steps: 3_000)
        try await train(vm, "FrozenLake")
        #expect(vm.trainingState(for: "FrozenLake").currentTimestep >= 3_000)
        #expect(vm.trainingState(for: "FrozenLake").earlyStop == nil)
    }

    @Test func testChange_duringTraining_stopsTheRun() async throws {
        let id = "FrozenLake"
        let vm = viewModel(.qLearning, steps: 1_000_000_000)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitUntil { vm.trainingState(for: id).episodeCount > 150 }
        #expect(vm.trainingState(for: id).status == .training)
        let settings = RunSettingsViewModel(environmentID: id, train: vm)
        settings.editEarlyStopping {
            $0.stopsAtGoal = true
            $0.goal = 0
        }
        #expect(settings.changeCount == 0)
        try await waitUntil { vm.trainingTasks[id] == nil }
        #expect(vm.trainingState(for: id).currentEarlyStop?.reason == .goal(0))
        await finish(vm)
    }

    private struct Run {
        var step = 0
        private var tally = EpisodeTally()
        private var tracker = EarlyStopTracker(TrainingState())

        mutating func play(
            _ episodes: Int, reward: Double, rule: EarlyStopRule
        ) -> EarlyStop.Reason? {
            for _ in 0..<episodes {
                step += 10
                tally.record(reward)
                if let reason = tracker.reason(
                    toStopAt: step, episodes: tally, trainingSeconds: 0, rule: rule)
                {
                    return reason
                }
            }
            return nil
        }
    }

    private func rule(_ settings: EarlyStopSettings, goal: Double? = 475) -> EarlyStopRule? {
        EarlyStopRule(settings, environmentGoal: goal, totalTimesteps: 10_000)
    }

    private func environment(_ algorithm: AlgorithmType) -> String {
        switch algorithm {
        case .qLearning, .sarsa: "FrozenLake"
        case .dqn, .ppo: "CartPole"
        case .sac, .td3: "Pendulum"
        }
    }

    private func viewModel(_ algorithm: AlgorithmType, steps: Int = 100_000) -> TrainViewModel {
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        vm.updateTrainingConfig(for: environment(algorithm)) {
            $0.algorithm = algorithm
            $0.totalTimesteps = steps
            $0.renderDuringTraining = false
            $0.dqn.bufferSize = 2_000
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 50
            $0.dqn.trainFrequency = 50
            $0.dqn.netArch = [8]
            $0.ppo.nSteps = 32
            $0.ppo.batchSize = 32
            $0.ppo.nEpochs = 1
            $0.sac.batchSize = 4
            $0.sac.netArch = [8]
            $0.sac.trainFrequency = 500
            $0.td3.batchSize = 4
            $0.td3.netArch = [8]
            $0.td3.trainFrequency = 500
        }
        return vm
    }

    private func train(_ vm: TrainViewModel, _ id: String) async throws {
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try #require(vm.trainingTasks[id] != nil)
        await finish(vm)
    }

    private func finish(_ vm: TrainViewModel) async {
        await vm.finishSaving()
        for _ in 0..<5 { await Task.yield() }
        await vm.finishSaving()
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition() {
            try #require(ContinuousClock.now < deadline)
            try await Task.sleep(for: .milliseconds(5))
        }
    }
}
