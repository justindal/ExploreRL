import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct ReplayRefillTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test(arguments: [AlgorithmType.dqn, .sac, .td3])
    func testContinue_withoutReplayData_collectsBeforeLearning(
        algorithm: AlgorithmType
    ) async throws {
        let run = try await crashedRun(algorithm)
        let id = run.environmentID
        let step = run.results.currentTimestep
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await vm.loadSession(run)
        #expect(vm.learningResumeStep(for: id) == step + 1_000)
        try vm.extendTraining(for: id, additionalTimesteps: 2_000)
        await vm.trainingTasks[id]?.value
        await vm.finishSaving()

        let state = vm.trainingState(for: id)
        #expect(state.status == .completed && state.currentTimestep == step + 2_000)
        #expect(vm.refills[id] == nil)
        let learned = lossSteps(of: state, algorithm).filter { $0 > step }
        #expect(try #require(learned.min()) >= step + 1_000)
        #expect(try !savesCollectingSettings(run.id))

        var expected = run.trainingConfig
        expected.totalTimesteps = step + 2_000
        #expect(vm.trainingConfig(for: id) == expected)
        let saved = try #require(storage.agent(withID: run.id))
        #expect(saved.trainingConfig == expected && saved.learningResumesAt == nil)
        #expect(storage.folder(for: run.id).replayData.fileExists)
    }

    @Test(arguments: [AlgorithmType.dqn, .sac, .td3])
    func testPause_whileRefilling_continuesTheRefillLater(algorithm: AlgorithmType) async throws {
        let run = try await crashedRun(algorithm, learningStarts: 4_500)
        let id = run.environmentID
        let step = run.results.currentTimestep
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await vm.loadSession(run)
        try vm.extendTraining(for: id, additionalTimesteps: 50_000)
        try await waitUntil {
            vm.isRefilling(id) && vm.trainingState(for: id).currentTimestep > step
        }
        await vm.pauseTraining(for: id)
        await vm.finishSaving()
        let paused = vm.trainingState(for: id).currentTimestep
        try #require(paused < step + 4_500)

        let saved = try #require(storage.agent(withID: run.id))
        #expect(saved.learningResumesAt == step + 4_500)
        #expect(saved.results.currentTimestep == paused)
        #expect(try !savesCollectingSettings(run.id))

        let later = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await later.loadSession(saved)
        #expect(later.refills[id]?.learningResumesAt == step + 4_500)
    }

    @Test func testKeep_beforeRefilling_remembersThatReplayDataIsMissing() async throws {
        let run = try await crashedRun(.dqn)
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await vm.loadSession(run)
        try await vm.saveSession(for: run.environmentID, name: "Kept")
        let kept = try #require(storage.listing().sessions.first)
        #expect(kept.id == run.id)
        #expect(kept.learningResumesAt == run.results.currentTimestep + 1_000)
    }

    @Test func testContinue_withReplayData_doesNotRefill() async throws {
        let run = try await crashedRun(.dqn, removesReplayData: false)
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await vm.loadSession(run)
        #expect(vm.refills[run.environmentID] == nil)
    }

    private func crashedRun(
        _ algorithm: AlgorithmType, learningStarts: Int = 50, removesReplayData: Bool = true
    ) async throws -> SavedSession {
        let id = algorithm == .dqn ? "CartPole" : "Pendulum"
        let vm = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        vm.updateTrainingConfig(for: id) {
            $0.algorithm = algorithm
            $0.totalTimesteps = 300
            $0.renderDuringTraining = false
            $0.dqn.bufferSize = 5_000
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = learningStarts
            $0.dqn.trainFrequency = 20
            $0.dqn.netArch = [8]
            $0.sac.bufferSize = 5_000
            $0.sac.batchSize = 4
            $0.sac.learningStarts = learningStarts
            $0.sac.trainFrequency = 20
            $0.sac.netArch = [8]
            $0.td3.bufferSize = 5_000
            $0.td3.batchSize = 4
            $0.td3.learningStarts = learningStarts
            $0.td3.trainFrequency = 20
            $0.td3.netArch = [8]
        }
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        await vm.trainingTasks[id]?.value
        await vm.finishSaving()
        #expect(vm.trainingState(for: id).status == .completed)
        let run = try #require(storage.listing().recentRuns.first)
        if removesReplayData {
            try FileManager.default.removeItem(at: storage.folder(for: run.id).replayData)
        }
        return run
    }

    private func lossSteps(of state: TrainingState, _ algorithm: AlgorithmType) -> [Int] {
        algorithm == .dqn ? state.history[.loss].steps : state.history[.criticLoss].steps
    }

    private func savesCollectingSettings(_ id: UUID) throws -> Bool {
        let files = try fixture.contents(of: storage.folder(for: id).checkpoint)
            .filter { $0.key.hasSuffix(".json") }
        try #require(!files.isEmpty)
        return files.values.contains { String(decoding: $0, as: UTF8.self).contains("\(Int.max)") }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition() {
            try #require(ContinuousClock.now < deadline)
            try await Task.sleep(for: .milliseconds(5))
        }
    }
}
