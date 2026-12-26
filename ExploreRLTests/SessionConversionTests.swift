import Foundation
import Testing

@testable import ExploreRL

struct SessionConversionTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testConvert_whenFolderIsFromVersion3_keepsEveryValue() throws {
        let id = UUID()
        let folder = try fixture.addOldAgent(id: id)
        let original = try storage.document(in: folder)
        #expect(original.history[.reward].values.count == 240)

        storage.convertSavedSessions()

        let saved = try #require(storage.listing().sessions.first)
        #expect(folder.hasSummary && folder.history.fileExists)
        #expect(saved.id == id)
        #expect(saved.name == "Cart Pole")
        #expect(saved.algorithmType == .dqn)
        #expect(saved.trainingConfig.dqn.netArch == [128, 128])
        #expect(saved.envSettings["gravity"] == .float(9.8))
        #expect(saved.results.currentTimestep == 12_000)
        #expect(saved.results.episodeCount == 240)
        #expect(saved.results.bestReward == original.history[.reward].values.max())
        #expect(saved.activeTrainingSeconds == 312.5)
        #expect(saved.timingStartTimestep == 0)
        #expect(saved.savedAt == Date(timeIntervalSince1970: 1_797_000_000))
        #expect(saved.modifiedAt == saved.savedAt)
        #expect(saved.origin == .saved)
        #expect(saved.appVersion == nil && saved.gymnazoVersion == nil && saved.parentID == nil)

        let json = try JSONDecoder.sessions.decode(
            OldSession.self, from: SessionStorageFixture.oldSessionFile())
        let restored = try TrainingState(
            results: saved.results, history: storage.history(in: folder))
        #expect(restored == json.trainingState)
    }

    @Test func testConvert_keepsTheOriginalFileAndCheckpoint() throws {
        let folder = try fixture.addOldAgent()
        let before = try fixture.contents(of: folder.url)
        storage.convertSavedSessions()
        let after = try fixture.contents(of: folder.url)
        #expect(before.allSatisfy { after[$0.key] == $0.value })
        #expect(Set(after.keys).subtracting(before.keys) == ["summary.json", "history.bin"])
        #expect(try fixture.isExcludedFromBackup(folder.replayData))
    }

    @Test func testConvert_whenInterruptedBeforeTheSummary_finishesNextTime() throws {
        let folder = try fixture.addOldAgent()
        try Data("half a file".utf8).write(to: folder.history)
        #expect(storage.listing().sessions.count == 1)

        storage.convertSavedSessions()

        #expect(folder.hasSummary)
        #expect(
            try storage.history(in: folder) == storage.document(in: folder).history)
    }

    @Test func testConvert_whenRepeated_changesNothing() throws {
        let id = UUID()
        let folder = try fixture.addOldAgent(id: id)
        storage.convertSavedSessions()
        _ = try storage.rename(id, to: "Renamed")
        let before = try fixture.contents(of: folder.url)
        storage.convertSavedSessions()
        #expect(try fixture.contents(of: folder.url) == before)
        #expect(storage.listSessions().map(\.name) == ["Renamed"])
    }

    @Test func testRename_beforeConversion_keepsTheCharts() throws {
        let id = UUID()
        let folder = try fixture.addOldAgent(id: id)
        #expect(try storage.rename(id, to: "Renamed").name == "Renamed")
        #expect(try storage.history(in: folder)[.reward].values.count == 240)
    }

    @Test func testConvert_whenOneAgentIsDamaged_leavesItUntouchedAndVisible() throws {
        let old = try SessionStorageFixture.oldSessionFile()
        let damaged = try fixture.addOldAgent(details: old.prefix(old.count / 2))
        let wrongType = try fixture.addOldAgent(
            details: Data(#"{"name": "Lost agent", "algorithmType": 3}"#.utf8))
        try fixture.addOldAgent()
        let before = try [damaged, wrongType].map { try fixture.contents(of: $0.url) }

        storage.convertSavedSessions()

        let listing = storage.listing()
        #expect(listing.sessions.count == 1)
        #expect(listing.unreadable.map(\.name) == ["Lost agent", "Unnamed agent"])
        #expect(listing.unreadable.allSatisfy { $0.reason == .damagedDetails })
        #expect(try [damaged, wrongType].map { try fixture.contents(of: $0.url) } == before)
    }

    @Test func testReading_whenTheNewFilesAreDamaged_usesTheOriginal() throws {
        let folder = try fixture.addOldAgent()
        let history = try storage.document(in: folder).history
        storage.convertSavedSessions()
        try Data("{".utf8).write(to: folder.summary)
        try Data("bad".utf8).write(to: folder.history)
        #expect(storage.listing().sessions.map(\.name) == ["Cart Pole"])
        #expect(try storage.history(in: folder) == history)
    }

    private struct OldSession: Decodable {
        let trainingState: TrainingState
    }
}

extension JSONDecoder {
    static var sessions: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
