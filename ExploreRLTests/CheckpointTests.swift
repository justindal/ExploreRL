import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct CheckpointTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testSettings_ofOldAgents_areOff() throws {
        let data = try JSONEncoder().encode(TrainingConfig())
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        object["checkpoints"] = nil
        let old = try JSONSerialization.data(withJSONObject: object)
        let config = try JSONDecoder().decode(TrainingConfig.self, from: old)
        #expect(config == TrainingConfig())
        #expect(!config.checkpoints.isOn)
    }

    @Test func testSettings_surviveSaving() throws {
        var config = TrainingConfig()
        config.checkpoints = CheckpointSettings(isOn: true, count: 5)
        let data = try JSONEncoder().encode(config)
        #expect(try JSONDecoder().decode(TrainingConfig.self, from: data) == config)
    }

    @Test func testOccasion_picksEvenStepsAndNewBests() {
        let checkpoints = storage.makeRunCheckpoints()
        #expect(checkpoints.occasion(at: 100, score: { 1 }) == nil)

        checkpoints.follow(.init(interval: 100, limit: 10), from: 0)
        #expect(checkpoints.occasion(at: 10, score: { 9 }) == nil)
        #expect(checkpoints.occasion(at: 21, score: { 1 }) == .newBest)
        #expect(checkpoints.occasion(at: 41, score: { 1 }) == nil)
        #expect(checkpoints.occasion(at: 60, score: { nil }) == nil)
        #expect(checkpoints.occasion(at: 80, score: { 2 }) == .newBest)
        #expect(checkpoints.occasion(at: 104, score: { 1 }) == .scheduled)
        #expect(checkpoints.occasion(at: 104, score: { 5 }) == nil)

        checkpoints.follow(nil, from: 104)
        #expect(checkpoints.occasion(at: 200, score: { 9 }) == nil)
    }

    @Test func testSave_keepsTheLimitAndTheBest() throws {
        let checkpoints = storage.makeRunCheckpoints()
        checkpoints.follow(.init(interval: 100, limit: 4), from: 0)
        for step in stride(from: 100, through: 1_000, by: 100) {
            try save(at: step, reward: step == 300 ? 50 : 10, to: checkpoints)
        }
        #expect(checkpoints.list.count == 4)
        #expect(checkpoints.list.best?.step == 300)
        #expect(checkpoints.list.last?.step == 1_000)
    }

    @Test func testSave_replacesTheLastBestBetweenEvenSteps() throws {
        let checkpoints = storage.makeRunCheckpoints()
        try save(at: 100, reward: 1, to: checkpoints)
        try save(at: 120, reward: 2, isScheduled: false, to: checkpoints)
        try save(at: 140, reward: 3, isScheduled: false, to: checkpoints)
        #expect(checkpoints.list.map(\.step) == [100, 140])
    }

    @Test func testSave_whenWritingFails_leavesNothingBehind() throws {
        let checkpoints = storage.makeRunCheckpoints()
        #expect(throws: CocoaError.self) {
            try checkpoints.save(at: 100, details: details(reward: 1)) { _ in
                throw CocoaError(.fileWriteOutOfSpace)
            }
        }
        #expect(checkpoints.list.isEmpty)
    }

    @Test func testBest_ignoresShortRuns() throws {
        let checkpoints = storage.makeRunCheckpoints()
        try save(at: 100, reward: 99, episodes: 3, to: checkpoints)
        #expect(checkpoints.list.best == nil)
        try save(at: 200, reward: 10, to: checkpoints)
        #expect(checkpoints.list.best?.step == 200)
    }

    @Test func testSaveAgent_carriesCheckpointsUpToItsStep() throws {
        let checkpoints = try checkpoints(at: [2_000, 4_000, 8_000])
        let session = SessionStorageFixture.session()
        let folder = try add(session, checkpoints: checkpoints)
        #expect(RunCheckpoints(savedIn: folder).list.map(\.step) == [2_000, 4_000])
        #expect(try fixture.isExcludedFromBackup(folder.checkpoints))
    }

    @Test func testExport_leavesOutCheckpoints() throws {
        let session = SessionStorageFixture.session()
        try add(session, checkpoints: checkpoints(at: [2_000]))
        let archive = try storage.exportSession(session)
        #expect(try storage.importSessions(from: archive) == 1)
        let copy = try #require(storage.listSessions().first { $0.id != session.id })
        #expect(!storage.folder(for: copy.id).checkpoints.fileExists)
    }

    @Test func testSync_leavesOutCheckpointsAndKeepsLocalOnes() throws {
        let session = SessionStorageFixture.session()
        let folder = try add(session, checkpoints: checkpoints(at: [2_000]))
        let directory = fixture.root.appending(path: "package")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let (version, package) = try storage.makePackage(for: session.id, in: directory)
        #expect(!directory.appending(path: "agent/checkpoints").fileExists)

        try storage.install(
            package, for: session.id, name: session.name, renamedAt: nil, replacing: version)
        #expect(RunCheckpoints(savedIn: folder).list.map(\.step) == [2_000])
        #expect(try fixture.isExcludedFromBackup(folder.checkpoints))
    }

    @Test func testSaveCheckpoint_asAgent_rewindsIt() throws {
        let session = SessionStorageFixture.session()
        let folder = try add(session, checkpoints: checkpoints(at: [2_000, 4_000]))
        let checkpoint = try #require(RunCheckpoints(savedIn: folder).list.first)
        let agent = try storage.saveCheckpoint(checkpoint, of: session, name: "Earlier")

        let saved = try #require(storage.agent(withID: agent.id))
        #expect(saved.name == "Earlier" && saved.origin == .saved && saved.id != session.id)
        #expect(saved.results.currentTimestep == 2_000)
        #expect(saved.results.episodeCount == 50)
        #expect(saved.activeTrainingSeconds == 7)
        let earlier = storage.folder(for: agent.id)
        #expect(try storage.history(in: earlier)[.reward].steps.last == 2_000)
        #expect(
            try fixture.contents(of: earlier.checkpoint)["policy.safetensors"]
                == Data("step 2000".utf8))
        #expect(RunCheckpoints(savedIn: earlier).list.map(\.step) == [2_000])
        #expect(storage.agent(withID: session.id)?.results.currentTimestep == 6_000)
    }

    @Test func testTraining_byDefault_savesNoCheckpoints() async throws {
        let vm = viewModel(.dqn, isOn: false)
        try await train(vm, .dqn)
        #expect(vm.runCheckpoints["CartPole"]?.isEmpty == true)
        #expect(!vm.showsCheckpoints(for: "CartPole"))
        let run = try #require(storage.listing().recentRuns.first)
        #expect(!storage.folder(for: run.id).checkpoints.fileExists)
    }

    @Test(arguments: [AlgorithmType.dqn, .ppo])
    func testTraining_withCheckpoints_learnsTheSame(algorithm: AlgorithmType) async throws {
        let id = environment(algorithm)
        var rewards: [[Double]] = []
        for isOn in [false, true] {
            let vm = viewModel(algorithm, isOn: isOn)
            vm.updateTrainingConfig(for: id) { $0.seed = "7" }
            vm.updateSetting(for: id, key: "seed", value: .string("7"))
            try await train(vm, algorithm)
            #expect(vm.runCheckpoints[id]?.isEmpty == !isOn)
            rewards.append(vm.trainingState(for: id).rewardHistory)
        }
        #expect(!rewards[0].isEmpty && rewards[0] == rewards[1])
    }

    @Test(arguments: [AlgorithmType.dqn, .ppo, .qLearning])
    func testGoBack_thenTraining_keepsTheOldRun(algorithm: AlgorithmType) async throws {
        let id = environment(algorithm)
        let vm = viewModel(algorithm)
        try await train(vm, algorithm)
        let total = vm.trainingState(for: id).currentTimestep
        let list = try #require(vm.runCheckpoints[id])
        #expect(list.count >= 4)
        let checkpoint = list[1]
        let old = try #require(storage.listing().recentRuns.first)
        #expect(RunCheckpoints(savedIn: storage.folder(for: old.id)).list.count == list.count)

        try await vm.goBack(to: checkpoint.step, for: id)
        let state = vm.trainingState(for: id)
        #expect(state.status == .paused && state.currentTimestep == checkpoint.step)
        #expect(state.episodeCount == checkpoint.details.episodeCount)
        #expect(state.rewardStepHistory.allSatisfy { $0 <= checkpoint.step })
        #expect(vm.runCheckpoints[id]?.map(\.step) == list.prefix(2).map(\.step))
        #expect((vm.refills[id] != nil) == algorithm.usesReplayData)

        vm.startTraining(for: id)
        try #require(vm.trainingTasks[id] != nil)
        await finish(vm)
        #expect(vm.trainingState(for: id).status == .completed)
        #expect(vm.trainingState(for: id).currentTimestep >= vm.trainingConfig(for: id).totalTimesteps)
        #expect(vm.trainingState(for: id).episodeCount >= checkpoint.details.episodeCount)

        let runs = storage.listing().recentRuns
        #expect(runs.count == 2)
        #expect(storage.agent(withID: old.id)?.results.currentTimestep == total)
        #expect(storage.agent(withID: old.id)?.results.episodeCount == old.results.episodeCount)
    }

    @Test func testGoBack_duringTraining_pausesFirst() async throws {
        let id = "CartPole"
        let vm = viewModel(.dqn, steps: 1_000_000)
        vm.changeCheckpoints(for: id) { $0.count = 2_000 }
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitUntil { (vm.runCheckpoints[id]?.count ?? 0) >= 2 }
        let step = try #require(vm.runCheckpoints[id]?.first?.step)
        try await vm.goBack(to: step, for: id)
        #expect(vm.trainingTasks[id] == nil)
        #expect(vm.trainingState(for: id).status == .paused)
        #expect(vm.trainingState(for: id).currentTimestep == step)
        let old = try #require(storage.listing().recentRuns.first)
        #expect(old.results.currentTimestep > step)
    }

    @Test func testGoBack_toAMissingCheckpoint_changesNothing() async throws {
        let vm = viewModel(.dqn)
        try await train(vm, .dqn)
        let state = vm.trainingState(for: "CartPole")
        await #expect(throws: TrainError.self) { try await vm.goBack(to: 7, for: "CartPole") }
        #expect(vm.trainingState(for: "CartPole") == state)
    }

    @Test func testChange_duringTraining_startsSaving() async throws {
        let id = "CartPole"
        let vm = viewModel(.dqn, steps: 1_000_000, isOn: false)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitUntil { vm.trainingState(for: id).currentTimestep > 0 }
        #expect(vm.runCheckpoints[id]?.isEmpty == true)
        vm.changeCheckpoints(for: id) { $0 = CheckpointSettings(isOn: true, count: 2_000) }
        try await waitUntil { vm.runCheckpoints[id]?.isEmpty == false }
        await vm.pauseTraining(for: id)
        await vm.finishSaving()
        #expect(vm.trainingState(for: id).status == .paused)
    }

    @Test func testSaveCheckpoint_ofARun_canBeLoaded() async throws {
        let id = "CartPole"
        let vm = viewModel(.dqn)
        try await train(vm, .dqn)
        let checkpoint = try #require(vm.runCheckpoints[id]?.first)
        try await vm.saveCheckpoint(checkpoint, for: id, name: "Early")
        #expect(vm.trainingState(for: id).status == .completed)

        let agent = try #require(storage.listing().sessions.first)
        #expect(agent.name == "Early" && agent.results.currentTimestep == checkpoint.step)
        let later = viewModel(.dqn)
        try await later.loadSession(agent)
        #expect(later.trainingState(for: id).currentTimestep == checkpoint.step)
        #expect(later.runCheckpoints[id]?.map(\.step) == [checkpoint.step])
        #expect(later.refills[id] != nil)
    }

    @Test func testOpenSession_atACheckpoint_continuesFromThere() async throws {
        let id = "CartPole"
        let vm = viewModel(.dqn)
        try await train(vm, .dqn)
        try await vm.saveSession(for: id, name: "Kept")
        let agent = try #require(storage.listing().sessions.first)
        let step = try #require(vm.runCheckpoints[id]?.first?.step)

        let later = viewModel(.dqn)
        await later.openSession(agent, at: step)?.value
        #expect(later.sessionErrors[id] == nil)
        #expect(later.trainingState(for: id).currentTimestep == step)
        #expect(later.trainingState(for: id).status == .paused)
        #expect(
            storage.agent(withID: agent.id)?.results.currentTimestep
                == agent.results.currentTimestep)
    }

    @Test func testReset_removesCheckpoints() async throws {
        let vm = viewModel(.dqn)
        try await train(vm, .dqn)
        await vm.resetTraining(for: "CartPole")
        #expect(vm.runCheckpoints["CartPole"] == nil)
        #expect(vm.trainingConfig(for: "CartPole").checkpoints.isOn)
    }

    @Test func testRunSettings_changeCheckpointsWithoutApplying() async throws {
        let id = "CartPole"
        let vm = viewModel(.dqn, isOn: false)
        try await train(vm, .dqn)
        let settings = RunSettingsViewModel(environmentID: id, train: vm)
        settings.editCheckpoints { $0.isOn = true }
        #expect(vm.trainingConfig(for: id).checkpoints.isOn)
        #expect(settings.changeCount == 0)
        #expect(vm.trainingState(for: id).currentTimestep > 0)
    }

    @Test func testMarks_followTheAverage() {
        let curve = RewardCurve(steps: [100, 200, 300], rewards: [0, 2, 4])
        let marks = curve.marks(at: [50, 150, 300, 400])
        #expect(marks.map(\.step) == [150, 300])
        #expect(marks.map(\.value) == [0.5, 2])
    }
}

extension CheckpointTests {
    private func environment(_ algorithm: AlgorithmType) -> String {
        algorithm == .qLearning ? "FrozenLake" : "CartPole"
    }

    private func viewModel(
        _ algorithm: AlgorithmType, steps: Int = 1_500, isOn: Bool = true
    ) -> TrainViewModel {
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        vm.updateTrainingConfig(for: environment(algorithm)) {
            $0.algorithm = algorithm
            $0.totalTimesteps = steps
            $0.renderDuringTraining = false
            $0.checkpoints = CheckpointSettings(isOn: isOn, count: 5)
            $0.dqn.bufferSize = 2_000
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 50
            $0.dqn.trainFrequency = 20
            $0.dqn.netArch = [8]
            $0.ppo.nSteps = 32
            $0.ppo.batchSize = 32
            $0.ppo.nEpochs = 1
        }
        return vm
    }

    private func train(_ vm: TrainViewModel, _ algorithm: AlgorithmType) async throws {
        let id = environment(algorithm)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try #require(vm.trainingTasks[id] != nil)
        await finish(vm)
        try #require(vm.trainingState(for: id).status == .completed)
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

    private func details(
        reward: Double, episodes: Int = 50, isScheduled: Bool = true
    ) -> RunCheckpoint.Details {
        RunCheckpoint.Details(
            episodeCount: episodes, averageReward: reward, trainingSeconds: 7,
            isScheduled: isScheduled)
    }

    private func save(
        at step: Int, reward: Double, episodes: Int = 50, isScheduled: Bool = true,
        to checkpoints: RunCheckpoints
    ) throws {
        try checkpoints.save(
            at: step,
            details: details(reward: reward, episodes: episodes, isScheduled: isScheduled)
        ) {
            try fixture.addCheckpoint(to: $0, weights: "step \(step)")
            try FileManager.default.removeItem(at: $0.appending(path: "replay_buffer"))
        }
    }

    private func checkpoints(at steps: [Int]) throws -> RunCheckpoints {
        let checkpoints = storage.makeRunCheckpoints()
        for step in steps { try save(at: step, reward: Double(step), to: checkpoints) }
        return checkpoints
    }

    @discardableResult
    private func add(
        _ session: SavedSession, checkpoints: RunCheckpoints
    ) throws -> SessionFolder {
        let checkpoint = fixture.root.appending(path: UUID().uuidString)
        try fixture.addCheckpoint(to: checkpoint)
        try storage.save(
            session, history: SessionStorageFixture.state.history, checkpoint: checkpoint,
            checkpoints: checkpoints)
        return storage.folder(for: session.id)
    }
}
