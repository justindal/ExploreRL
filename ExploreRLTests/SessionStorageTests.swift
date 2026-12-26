import Foundation
import Testing

@testable import ExploreRL

struct SessionStorageTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testSave_writesTheThreeParts() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.url.path)
        #expect(names.sorted() == ["checkpoint", "history.bin", "summary.json"])
        #expect(storage.listing() == SessionListing(sessions: [session]))
        #expect(try storage.history(in: folder) == SessionStorageFixture.state.history)
        #expect(try fixture.isExcludedFromBackup(folder.replayData))
        #expect(try !fixture.isExcludedFromBackup(folder.checkpoint))
    }

    @Test func testListing_doesNotReadTheSeriesFile() throws {
        let folder = try fixture.addAgent()
        try Data("not a series file".utf8).write(to: folder.history)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0], ofItemAtPath: folder.history.path)
        let listing = storage.listing()
        #expect(listing.sessions.first?.results.bestReward == 50)
        #expect(listing.unreadable.isEmpty)
        #expect(throws: (any Error).self) { try storage.history(in: folder) }
    }

    @Test func testDamagedCharts_areReportedAndTheAgentStillExports() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        try Data("bad".utf8).write(to: folder.history)
        #expect(throws: SessionReadError.damagedCharts) { try storage.history(in: folder) }
        let archive = try storage.exportSession(session)
        #expect(try SessionStorageFixture().storage.importSessions(from: archive) == 1)
    }

    @Test func testSave_whenItFails_keepsTheOldCopy() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        let before = try fixture.contents(of: folder.url)
        var changed = session
        changed.name = "Newer"

        #expect(throws: (any Error).self) {
            try storage.save(
                changed, history: TrainingHistory(),
                checkpoint: fixture.root.appending(path: "missing"))
        }
        #expect(throws: CancellationError.self) {
            try storage.replaceFolder(for: session.id) { staged in
                try fixture.addCheckpoint(to: staged.checkpoint, weights: "newer")
                try storage.write(changed, to: staged)
                throw CancellationError()
            }
        }
        #expect(try fixture.contents(of: folder.url) == before)
        #expect(storage.listSessions() == [session])
    }

    @Test func testSave_overAnExistingAgent_replacesTheWholeFolder() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        try Data().write(to: folder.document)
        let checkpoint = fixture.root.appending(path: "newer")
        try fixture.addCheckpoint(to: checkpoint, weights: "newer")
        var changed = session
        changed.name = "Newer"
        try storage.save(changed, history: TrainingHistory(), checkpoint: checkpoint)
        #expect(storage.listing() == SessionListing(sessions: [changed]))
        #expect(!folder.hasDocument)
        #expect(try storage.history(in: folder).isEmpty)
        let weights = folder.checkpoint.appending(path: "policy.safetensors")
        #expect(try Data(contentsOf: weights) == Data("newer".utf8))
        #expect(try fixture.isExcludedFromBackup(folder.replayData))
    }

    @Test func testLaunch_removesOnlyLeftoversFromEarlierLaunches() async throws {
        let earlier = SessionStorage(root: fixture.root)
        try await earlier.leaveStagingBehind()
        let staging = fixture.root.appending(path: ".Staging")
        #expect(try FileManager.default.contentsOfDirectory(atPath: staging.path).count == 1)

        try storage.withStagingDirectory { current in
            storage.removeLeftoverStaging()
            #expect(current.fileExists)
            let remaining = try FileManager.default.contentsOfDirectory(atPath: staging.path)
            #expect(remaining.count == 1)
        }
        await SessionStorage(root: fixture.root).prepareForLaunch()
        #expect(try FileManager.default.contentsOfDirectory(atPath: staging.path).isEmpty)
    }

    @Test func testRename_keepsEveryOtherField() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        let renamed = try storage.rename(session.id, to: "New name")
        var expected = session
        expected.name = "New name"
        expected.modifiedAt = renamed.modifiedAt
        expected.renamedAt = renamed.renamedAt
        #expect(renamed == expected)
        #expect(renamed.renamedAt != nil)
        #expect(renamed.modifiedAt > session.modifiedAt)
        let saved = try #require(storage.listSessions().first)
        #expect(saved.name == "New name" && saved.parentID == session.parentID)
        #expect(try storage.history(in: folder) == SessionStorageFixture.state.history)
    }

    @Test func testListing_explainsWhyAnAgentCannotBeRead() throws {
        let newer = try fixture.addAgent(SessionStorageFixture.session(name: "A newer agent"))
        var json = try #require(
            JSONSerialization.jsonObject(with: Data(contentsOf: newer.summary)) as? [String: Any])
        json["formatVersion"] = 99
        try JSONSerialization.data(withJSONObject: json).write(to: newer.summary)
        let missing = storage.folder(for: UUID())
        try fixture.addCheckpoint(to: missing.checkpoint)
        try FileManager.default.createDirectory(
            at: storage.folder(for: UUID()).url, withIntermediateDirectories: true)

        let unreadable = storage.listing().unreadable
        #expect(unreadable.map(\.name) == ["A newer agent", "Unnamed agent"])
        #expect(unreadable.map(\.reason) == [.newerVersion, .missingDetails])
        try storage.delete(unreadable[0].folder)
        #expect(storage.listing().unreadable.map(\.folder.url.lastPathComponent)
            == [missing.url.lastPathComponent])
    }

    @Test @MainActor func testLibrary_showsSharesAndDeletesAnUnreadableAgent() throws {
        try fixture.addAgent()
        let folder = try fixture.addOldAgent(details: Data(#"{"name": "Broken"}"#.utf8))
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()
        let broken = try #require(library.unreadableSessions.first)
        #expect(library.sessions.count == 1 && broken.name == "Broken")
        #expect(try library.exportSession(broken).lastPathComponent == "Broken.xrlsession")
        library.delete(broken)
        #expect(library.unreadableSessions.isEmpty && !folder.url.fileExists)
        #expect(library.sessions.count == 1)
    }
}

extension SessionStorage {
    fileprivate func leaveStagingBehind() async throws {
        try withStagingDirectory { url in
            let copy = url.deletingLastPathComponent().appending(path: "left behind")
            try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
        }
    }
}
