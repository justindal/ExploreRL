import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct SavedAgentTrainingTests {
    private let id = "CartPole"
    private let storage = SessionStorage.shared

    @Test func testKeepTraining_recordsTheAgentItCameFrom() async throws {
        let vm = try await trainedAgent()
        let first = try await save(vm, name: "Storage fixture")
        defer { try? storage.delete(sessionID: first.id) }
        #expect(first.parentID == nil && first.origin == .saved)
        #expect(first.appVersion == AppRelease.version && first.appVersion != nil)
        #expect(first.gymnazoVersion == GymnazoRelease.version)
        #expect(first.environmentVersion == EnvironmentVersion.current(for: id))

        let continued = TrainViewModel()
        try await continued.loadSession(first)
        #expect(continued.trainingState(for: id).history == vm.trainingState(for: id).history)
        let second = try await save(continued, name: "Storage fixture 2")
        defer { try? storage.delete(sessionID: second.id) }
        #expect(second.parentID == first.id)

        await continued.resetTraining(for: id)
        #expect(continued.parentSessionIDs[id] == nil)
    }

    @Test func testKeepTraining_afterConversionAndWithoutReplayData() async throws {
        let vm = try await trainedAgent()
        let saved = try await save(vm, name: "Storage fixture")
        defer { try? storage.delete(sessionID: saved.id) }
        let folder = storage.folder(for: saved.id)
        #expect(folder.replayData.fileExists)
        try storage.write(
            SessionDocument(session: saved, history: storage.history(in: folder)), to: folder)
        try FileManager.default.removeItem(at: folder.summary)
        try FileManager.default.removeItem(at: folder.history)
        try FileManager.default.removeItem(at: folder.replayData)
        try storage.convertIfNeeded(folder)

        let converted = try storage.librarySession(in: folder)
        let continued = TrainViewModel()
        try await continued.loadSession(converted)
        try continued.extendTraining(for: id, additionalTimesteps: 8)
        try #require(continued.trainingTasks[id] != nil)
        await continued.trainingTasks[id]?.value
        #expect(continued.trainingState(for: id).status == .completed)
        #expect(continued.trainingState(for: id).currentTimestep == 16)
    }

    private func trainedAgent() async throws -> TrainViewModel {
        let vm = TrainViewModel()
        vm.updateTrainingConfig(for: id) {
            $0.algorithm = .dqn
            $0.totalTimesteps = 8
            $0.renderDuringTraining = false
            $0.dqn.bufferSize = 64
            $0.dqn.batchSize = 4
            $0.dqn.learningStarts = 0
            $0.dqn.netArch = [8]
        }
        await vm.loadEnv(id: id)
        vm.startTraining(for: id)
        await vm.trainingTasks[id]?.value
        try #require(vm.trainingState(for: id).status == .completed)
        return vm
    }

    private func save(_ vm: TrainViewModel, name: String) async throws -> SavedSession {
        let snapshot = try await vm.makeSnapshot(for: id)
        defer { storage.discard(snapshot) }
        return try storage.saveSnapshot(snapshot, name: name)
    }
}
