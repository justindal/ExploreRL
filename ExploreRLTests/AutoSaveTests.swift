import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct AutoSaveTests {
    private let id = "CartPole"
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testAutoSave_writesOneEntryAcrossManySaves() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        let run = try #require(vm.recentRuns[id])
        #expect(storage.listing().recentRuns.map(\.id) == [run.id])
        #expect(storage.listing().recentRuns.first?.results.currentTimestep == 600)
        #expect(storage.folder(for: run.id).replayData.fileExists)

        try vm.extendTraining(for: id, additionalTimesteps: 200)
        await finish(vm)
        let entries = storage.listing().recentRuns
        #expect(entries.map(\.id) == [run.id])
        #expect(entries.first?.results.currentTimestep == 800)
        #expect(storage.listing().sessions.isEmpty)
    }

    @Test func testForceQuit_betweenLightSaves_leavesARunThatContinues() async throws {
        let vm = viewModel(steps: 1_000_000)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitForSave(vm)
        let run = try #require(vm.recentRuns[id])
        let copy = SessionStorageFixture()
        try FileManager.default.createDirectory(
            at: copy.storage.sessionsDirectory, withIntermediateDirectories: true)
        try FileManager.default.copyItem(
            at: storage.folder(for: run.id).url, to: copy.storage.folder(for: run.id).url)
        await vm.pauseTraining(for: id)
        await vm.finishSaving()

        let saved = try #require(copy.storage.listing().recentRuns.first)
        #expect(!copy.storage.folder(for: run.id).replayData.fileExists)
        let history = try copy.storage.history(in: copy.storage.folder(for: run.id))
        #expect(history[.reward].steps.allSatisfy { $0 <= saved.results.currentTimestep })
        #expect(history[.episodeLength].steps.count == saved.results.episodeCount)

        let later = TrainViewModel(storage: copy.storage, autoSaveTiming: .standard)
        try await later.loadSession(saved)
        #expect(later.refills[id] != nil)
        #expect(later.trainingState(for: id).currentTimestep == saved.results.currentTimestep)
        try later.extendTraining(for: id, additionalTimesteps: 400)
        await finish(later)
        #expect(later.trainingState(for: id).status == .completed)
        #expect(copy.storage.listing().recentRuns.map(\.id) == [run.id])
    }

    @Test func testShortRun_withoutAFinishedEpisode_isNotStored() async throws {
        let vm = viewModel(steps: 4)
        try await train(vm)
        #expect(vm.trainingState(for: id).episodeCount == 0)
        #expect(storage.listing().recentRuns.isEmpty)
    }

    @Test func testLightSave_waitsForTheFirstSaveTime() async throws {
        let vm = viewModel(
            steps: 1_000_000,
            timing: AutoSaveTiming(firstSave: .seconds(60), interval: .seconds(60)))
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitUntil { vm.trainingState(for: id).episodeCount > 3 }
        #expect(storage.listing().recentRuns.isEmpty)
        await vm.pauseTraining(for: id)
        await vm.finishSaving()
        #expect(storage.listing().recentRuns.count == 1)
    }

    @Test func testPause_twiceAtTheSameStep_savesOnce() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        let first = try #require(storage.listing().recentRuns.first)
        vm.saveRun(for: id)
        await vm.finishSaving()
        #expect(storage.listing().recentRuns.first?.modifiedAt == first.modifiedAt)
    }

    @Test func testKeep_thenContinue_leavesTheKeptAgentUnchanged() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        let runID = try #require(vm.recentRuns[id]?.id)
        try await vm.saveSession(for: id, name: "Kept")
        let kept = try #require(storage.listing().sessions.first)
        #expect(kept.id == runID && kept.name == "Kept")
        #expect(storage.listing().recentRuns.isEmpty)
        let before = try fixture.contents(of: storage.folder(for: kept.id).url)

        try vm.extendTraining(for: id, additionalTimesteps: 300)
        await finish(vm)
        #expect(try fixture.contents(of: storage.folder(for: kept.id).url) == before)
        let next = try #require(storage.listing().recentRuns.first)
        #expect(next.id != kept.id && next.parentID == kept.id)
        #expect(vm.updatableAgent(for: id)?.id == kept.id)
    }

    @Test func testKeepFromLibrary_whileTraining_movesTheRunToANewEntry() async throws {
        let vm = viewModel(steps: 1_000_000)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitForSave(vm)
        let runID = try #require(vm.recentRuns[id]?.id)
        _ = try storage.keepRun(runID, as: "Kept")
        let before = try fixture.contents(of: storage.folder(for: runID).url)
        try await waitUntil { storage.listing().recentRuns.first?.id != nil }
        try await waitUntil { vm.recentRuns[id]?.id != runID }
        await vm.pauseTraining(for: id)
        await vm.finishSaving()

        #expect(try fixture.contents(of: storage.folder(for: runID).url) == before)
        let next = storage.listing().recentRuns
        #expect(next.count == 1 && next.first?.parentID == runID)
        #expect(next.first?.results.currentTimestep == vm.trainingState(for: id).currentTimestep)
    }

    @Test func testUpdate_replacesTheAgentTheRunCameFrom() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        try await vm.saveSession(for: id, name: "Parent")
        let parent = try #require(storage.listing().sessions.first)

        let later = TrainViewModel(storage: storage, autoSaveTiming: .standard)
        try await later.loadSession(parent)
        try later.extendTraining(for: id, additionalTimesteps: 300)
        await finish(later)
        #expect(storage.listing().recentRuns.first?.parentID == parent.id)
        let agent = try #require(later.updatableAgent(for: id))
        try await later.updateAgent(agent.id, from: id)

        let updated = try #require(storage.listing().sessions.first)
        #expect(storage.listing().sessions.count == 1 && storage.listing().recentRuns.isEmpty)
        #expect(updated.id == parent.id && updated.name == "Parent")
        #expect(updated.results.currentTimestep == 900)
        #expect(updated.modifiedAt >= parent.modifiedAt)
    }

    @Test func testUpdate_whenParentWasDeleted_isNotOffered() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        try await vm.saveSession(for: id, name: "Parent")
        let parent = try #require(storage.listing().sessions.first)
        try vm.extendTraining(for: id, additionalTimesteps: 100)
        await finish(vm)
        try storage.delete(sessionID: parent.id)

        #expect(vm.updatableAgent(for: id) == nil)
        try await vm.saveSession(for: id, name: "Kept anyway")
        #expect(storage.listing().sessions.map(\.name) == ["Kept anyway"])
    }

    @Test func testFailedSave_leavesTrainingRunningWithOneNotice() async throws {
        let vm = viewModel(steps: 600)
        try Data().write(to: fixture.root)
        try await train(vm)
        #expect(vm.trainingState(for: id).status == .completed)
        #expect(vm.trainingState(for: id).currentTimestep == 600)
        #expect(vm.autoSaveNotices[id] == "This run couldn't be saved automatically.")

        try FileManager.default.removeItem(at: fixture.root)
        try vm.extendTraining(for: id, additionalTimesteps: 100)
        await finish(vm)
        #expect(vm.autoSaveNotices[id] == nil)
        #expect(storage.listing().recentRuns.count == 1)
    }

    @Test func testReset_leavesTheEntryAndStartsANewOne() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        await vm.resetTraining(for: id)
        try await train(vm)
        #expect(storage.listing().recentRuns.count == 2)
    }

    @Test func testQuitting_pausesAndSavesARunningAgent() async throws {
        let vm = viewModel(steps: 1_000_000, timing: .standard)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitUntil { vm.trainingState(for: id).episodeCount > 1 }
        #expect(vm.hasUnsavedRuns)
        await vm.saveBeforeQuitting()

        #expect(!vm.hasUnsavedRuns && vm.trainingState(for: id).status == .paused)
        let run = try #require(storage.listing().recentRuns.first)
        #expect(run.results.currentTimestep == vm.trainingState(for: id).currentTimestep)
        #expect(storage.folder(for: run.id).replayData.fileExists)
    }

    @Test func testOpeningTheActiveRun_doesNotInterruptIt() async throws {
        let vm = viewModel(steps: 1_000_000)
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        try await waitForSave(vm)
        let run = try #require(storage.listing().recentRuns.first)
        #expect(vm.openSession(run) == nil)
        #expect(vm.trainingState(for: id).status == .training)
        await vm.pauseTraining(for: id)
        await vm.finishSaving()
    }

    @Test func testDeletedRun_comesBackOnlyAfterMoreTraining() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        let run = try #require(storage.listing().recentRuns.first)
        try storage.delete(sessionID: run.id)
        vm.saveRun(for: id)
        await vm.finishSaving()
        #expect(storage.listing().recentRuns.isEmpty)

        try vm.extendTraining(for: id, additionalTimesteps: 100)
        await finish(vm)
        #expect(storage.listing().recentRuns.map(\.id) == [run.id])
    }

    @Test(arguments: [AlgorithmType.dqn, .ppo, .qLearning])
    func testAutoSave_doesNotChangeTraining(algorithm: AlgorithmType) async throws {
        let environment = algorithm == .qLearning ? "FrozenLake" : id
        var histories: [TrainingHistory] = []
        for timing in [nil, AutoSaveTiming(firstSave: .zero, interval: .milliseconds(20))] {
            let vm = viewModel(
                steps: 1_500, environment: environment, algorithm: algorithm, timing: timing)
            vm.updateTrainingConfig(for: environment) { $0.seed = "7" }
            vm.updateSetting(for: environment, key: "seed", value: .string("7"))
            try await train(vm, environment: environment)
            histories.append(vm.trainingState(for: environment).history)
        }
        #expect(!histories[0].isEmpty)
        #expect(histories[0][.reward] == histories[1][.reward])
        #expect(histories[0][.loss] == histories[1][.loss])
    }

    @Test(arguments: [AlgorithmType.dqn, .ppo, .qLearning])
    func testTraining_keepsVersionsThatLoad(algorithm: AlgorithmType) async throws {
        let environment = algorithm == .qLearning ? "FrozenLake" : id
        let vm = viewModel(steps: 1_000, environment: environment, algorithm: algorithm)
        try await train(vm, environment: environment)
        let run = try #require(storage.listing().recentRuns.first)
        let versions = LearningVersion.list(in: storage.folder(for: run.id).versions)
        #expect(versions.map(\.step) == [0, 100, 250, 500])
        let contents = try versions.map { try fixture.contents(of: $0.checkpoint) }
        #expect(Set(contents).count == versions.count)
        for version in versions {
            let agent = try await SessionAgent.load(run, from: version.checkpoint)
            _ = try await agent.evaluate(episodes: 1)
        }
    }

    @Test func testKeepAndContinue_addsToTheVersions() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        try await vm.saveSession(for: id, name: "Kept")
        let kept = try #require(storage.listing().sessions.first)
        #expect(LearningVersion.list(in: storage.folder(for: kept.id).versions).map(\.step) == [0, 60, 150, 300])

        let later = viewModel(steps: 600)
        try await later.loadSession(kept)
        try later.extendTraining(for: id, additionalTimesteps: 600)
        await finish(later)
        let run = try #require(storage.listing().recentRuns.first)
        #expect(LearningVersion.list(in: storage.folder(for: run.id).versions).map(\.step) == [0, 150, 300, 600])
    }

    @Test func testReset_startsWithNewVersions() async throws {
        let vm = viewModel(steps: 600)
        try await train(vm)
        await vm.resetTraining(for: id)
        #expect(vm.learningVersions[id] == nil)
        try await train(vm)
        #expect(vm.learningVersions[id]?.steps == [0, 60, 150, 300])
    }

    private func viewModel(
        steps: Int, environment: String = "CartPole", algorithm: AlgorithmType = .dqn,
        timing: AutoSaveTiming? = AutoSaveTiming(firstSave: .zero, interval: .milliseconds(50))
    ) -> TrainViewModel {
        let vm = TrainViewModel(storage: storage, autoSaveTiming: timing)
        vm.updateTrainingConfig(for: environment) {
            $0.algorithm = algorithm
            $0.totalTimesteps = steps
            $0.renderDuringTraining = false
            $0.dqn.bufferSize = 2_000
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 50
            $0.dqn.netArch = [8]
        }
        return vm
    }

    private func train(_ vm: TrainViewModel, environment: String? = nil) async throws {
        let environment = environment ?? id
        await vm.loadEnv(id: environment)
        vm.startTraining(for: environment)
        try #require(vm.trainingTasks[environment] != nil)
        await finish(vm)
        try #require(vm.trainingState(for: environment).status == .completed)
    }

    private func finish(_ vm: TrainViewModel) async {
        await vm.finishSaving()
        for _ in 0..<5 { await Task.yield() }
        await vm.finishSaving()
    }

    private func waitForSave(_ vm: TrainViewModel) async throws {
        try await waitUntil { !storage.listing().recentRuns.isEmpty }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition() {
            try #require(ContinuousClock.now < deadline)
            try await Task.sleep(for: .milliseconds(20))
        }
    }
}
