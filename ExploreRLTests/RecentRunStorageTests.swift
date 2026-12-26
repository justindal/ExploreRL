import Foundation
import Testing

@testable import ExploreRL

struct RecentRunStorageTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testSaveRun_manyTimes_updatesOneEntryInPlace() async throws {
        let run = run()
        for step in 1...5 {
            var next = run
            next.results.currentTimestep = step * 1_000
            try await save(next, weights: "weights \(step)")
        }

        #expect(storage.listing().sessions.isEmpty)
        #expect(storage.listing().recentRuns.map(\.id) == [run.id])
        #expect(storage.listing().recentRuns.first?.results.currentTimestep == 5_000)
        #expect(try weights(of: run.id) == "weights 5")
    }

    @Test func testSaveRun_whenLightSaveReplacesFullSave_removesReplayData() async throws {
        let run = run()
        try await save(run)
        #expect(storage.folder(for: run.id).replayData.fileExists)
        try await save(run, weights: "light", hasReplayData: false)

        #expect(!storage.folder(for: run.id).replayData.fileExists)
        #expect(try weights(of: run.id) == "light")
        #expect(
            try storage.history(in: storage.folder(for: run.id))
                == SessionStorageFixture.state.history)
    }

    @Test func testSaveRun_whenCheckpointIsMissing_keepsTheLastSave() async throws {
        let run = run()
        try await save(run)
        let before = try fixture.contents(of: storage.folder(for: run.id).url)
        await #expect(throws: (any Error).self) {
            try await storage.saveRun(
                run, history: TrainingHistory(), checkpoint: fixture.root.appending(path: "none"),
                protecting: [])
        }
        #expect(try fixture.contents(of: storage.folder(for: run.id).url) == before)
    }

    @Test func testSaveRun_whenRunWasKept_leavesTheAgentUntouched() async throws {
        let run = run()
        try await save(run)
        let kept = try storage.keepRun(run.id, as: "Kept")
        let before = try fixture.contents(of: storage.folder(for: run.id).url)

        await #expect(throws: RecentRunError.alreadyKept) {
            try await save(run, weights: "later")
        }
        #expect(try fixture.contents(of: storage.folder(for: run.id).url) == before)
        #expect(kept.id == run.id && kept.name == "Kept" && kept.origin == .saved)
        #expect(storage.listing().sessions.map(\.id) == [run.id])
        #expect(storage.listing().recentRuns.isEmpty)
    }

    @Test func testUpdateAgent_replacesContentsAndKeepsIdentity() async throws {
        let agent = SessionStorageFixture.session(name: "Parent")
        try fixture.addAgent(agent)
        var run = run(parentID: agent.id)
        run.results.currentTimestep = 9_000
        try await save(run, weights: "newer")

        let updated = try storage.updateAgent(agent.id, from: run)
        let stored = try #require(storage.agent(withID: agent.id))
        #expect(stored.name == "Parent" && stored.savedAt == agent.savedAt)
        #expect(stored.origin == agent.origin && stored.parentID == agent.parentID)
        #expect(stored.results.currentTimestep == 9_000)
        #expect(updated.modifiedAt > agent.modifiedAt)
        #expect(try weights(of: agent.id) == "newer")
        #expect(storage.listing().recentRuns.isEmpty)
        #expect(storage.listing().sessions.count == 1)
    }

    @Test func testUpdateAgent_whenRunIsBroken_changesNothing() async throws {
        let agent = SessionStorageFixture.session()
        try fixture.addAgent(agent)
        let run = run(parentID: agent.id)
        try await save(run)
        try FileManager.default.removeItem(at: storage.folder(for: run.id).checkpoint)
        let before = try fixture.contents(of: storage.folder(for: agent.id).url)

        #expect(throws: (any Error).self) { try storage.updateAgent(agent.id, from: run) }
        #expect(try fixture.contents(of: storage.folder(for: agent.id).url) == before)
        #expect(storage.agent(withID: run.id) != nil)
    }

    @Test func testUpdateAgent_whenParentWasDeleted_keepsTheRun() async throws {
        let run = run(parentID: UUID())
        try await save(run)
        #expect(throws: RecentRunError.agentMissing) {
            try storage.updateAgent(run.parentID!, from: run)
        }
        #expect(storage.agent(withID: run.id) != nil)
    }

    @Test func testPruning_keepsTenNewestAndProtectedRuns() async throws {
        let agent = SessionStorageFixture.session()
        try fixture.addAgent(agent)
        var ids: [UUID] = []
        for index in 0..<13 {
            var run = run()
            run.modifiedAt = Date(timeIntervalSince1970: 1_797_000_000 + Double(index) * 60)
            ids.append(run.id)
            try await save(run, protecting: [ids[0]])
        }

        let kept = Set(storage.listing().recentRuns.map(\.id))
        #expect(kept == Set(ids.suffix(10) + [ids[0]]))
        #expect(storage.agent(withID: agent.id) != nil)
    }

    @Test func testPruning_keepsReplayDataOfTwoNewestAndProtectedRuns() async throws {
        var agent = SessionStorageFixture.session()
        agent.modifiedAt = Date(timeIntervalSince1970: 1_000)
        try fixture.addAgent(agent)
        var ids: [UUID] = []
        for index in 0..<5 {
            var run = run()
            run.modifiedAt = Date(timeIntervalSince1970: 1_797_000_000 + Double(index) * 60)
            ids.append(run.id)
            try await save(run, protecting: [ids[0]])
        }

        let withReplayData = ids.filter { storage.folder(for: $0).replayData.fileExists }
        #expect(withReplayData == [ids[0], ids[3], ids[4]])
        #expect(storage.folder(for: agent.id).replayData.fileExists)
        #expect(storage.listing().recentRuns.count == 5)
        for id in ids {
            #expect(try weights(of: id) == "weights")
            #expect(
                try storage.history(in: storage.folder(for: id))
                    == SessionStorageFixture.state.history)
        }
    }

    @Test func testPruning_leavesKeptRunsAlone() async throws {
        let first = run()
        try await save(first)
        _ = try storage.keepRun(first.id, as: "Kept")
        for _ in 0..<4 { try await save(run()) }
        #expect(storage.folder(for: first.id).replayData.fileExists)
    }

    @Test func testExportAll_leavesOutRecentRuns() async throws {
        let agent = SessionStorageFixture.session()
        try fixture.addAgent(agent)
        try await save(run())
        let archive = try await storage.exportAllSessions()
        let other = SessionStorageFixture()
        #expect(try other.storage.importSessions(from: archive) == 1)
        #expect(other.storage.listing().recentRuns.isEmpty)
        #expect(storage.listSessions().map(\.id) == [agent.id])
    }

    private func run(parentID: UUID? = nil) -> SavedSession {
        var session = SessionStorageFixture.session()
        session.origin = .autosaved
        session.parentID = parentID
        return session
    }

    private func save(
        _ run: SavedSession, weights: String = "weights", hasReplayData: Bool = true,
        protecting: Set<UUID> = []
    ) async throws {
        let checkpoint = fixture.root.appending(path: UUID().uuidString)
        try fixture.addCheckpoint(to: checkpoint, weights: weights)
        if !hasReplayData {
            try FileManager.default.removeItem(at: checkpoint.appending(path: "replay_buffer"))
        }
        try await storage.saveRun(
            run, history: SessionStorageFixture.state.history, checkpoint: checkpoint,
            protecting: protecting)
    }

    private func weights(of id: UUID) throws -> String {
        let url = storage.folder(for: id).checkpoint.appending(path: "policy.safetensors")
        return String(decoding: try Data(contentsOf: url), as: UTF8.self)
    }
}
