import Foundation
import Testing

@testable import ExploreRL

struct SessionTransferTests {
    private let fixture = SessionStorageFixture()
    private let other = SessionStorageFixture()

    @Test func testExportAndImport_keepEveryField() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session)
        let archive = try fixture.storage.exportSession(session)
        #expect(try other.storage.importSessions(from: archive) == 1)
        #expect(other.storage.listing() == SessionListing(sessions: [session]))
        let imported = other.storage.folder(for: session.id)
        #expect(try other.storage.history(in: imported) == SessionStorageFixture.state.history)
        #expect(try other.contents(of: imported.checkpoint) == fixture.contents(of: folder.checkpoint))
        #expect(try other.isExcludedFromBackup(imported.replayData))
    }

    @Test func testExportAndImport_keepLearningVersions() throws {
        let session = SessionStorageFixture.session()
        let folder = try fixture.addAgent(session, versions: [0, 600, 3_000])
        let archive = try fixture.storage.exportSession(session)
        #expect(try other.storage.importSessions(from: archive) == 1)
        let imported = other.storage.folder(for: session.id)
        #expect(LearningVersion.list(in: imported.versions).map(\.step) == [0, 600, 3_000])
        #expect(try other.contents(of: imported.versions) == fixture.contents(of: folder.versions))
    }

    @Test func testImport_whenTheAgentIsAlreadySaved_addsACopyWithEveryField() throws {
        let session = SessionStorageFixture.session()
        try fixture.addAgent(session)
        let archive = try fixture.storage.exportSession(session)
        #expect(try fixture.storage.importSessions(from: archive) == 1)
        var copy = try #require(fixture.storage.listSessions().first { $0.id != session.id })
        copy.id = session.id
        #expect(copy == session)
    }

    @Test func testImport_ofAVersion3Archive_restoresTheAgent() throws {
        let id = try #require(UUID(uuidString: "6F1D2A34-5B6C-4D7E-8F90-A1B2C3D4E5F6"))
        let folder = try fixture.addOldAgent(id: id)
        let archive = try fixture.storage.archiveAsVersion3(folder)
        #expect(try other.storage.importSessions(from: archive) == 1)
        let imported = other.storage.folder(for: id)
        #expect(other.storage.listSessions().map(\.id) == [id])
        #expect(try other.storage.history(in: imported)[.reward].values.count == 240)
        #expect(!imported.hasDocument && imported.hasSummary)
    }

    @Test func testExport_keepsTheFileThatVersion3Reads() throws {
        let session = SessionStorageFixture.session()
        let document = SessionDocument(
            session: session, history: SessionStorageFixture.state.history)
        let folder = SessionFolder(url: fixture.root)
        try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
        try fixture.storage.write(document, to: folder)
        let old = try JSONDecoder.sessions.decode(
            Version3Session.self, from: Data(contentsOf: folder.document))
        #expect(old.id == session.id && old.name == session.name)
        #expect(old.trainingState.rewardHistory == SessionStorageFixture.state.rewardHistory)
        #expect(old.trainingState.meanReward == SessionStorageFixture.state.meanReward)
        #expect(old.trainingConfig == session.trainingConfig)
        #expect(old.observationVersion == 5)
    }

    @Test func testExportAll_withADamagedAgent_importsTheRestAndSaysSo() async throws {
        let session = SessionStorageFixture.session()
        try fixture.addAgent(session)
        try fixture.addOldAgent(details: Data(#"{"name": "Broken"}"#.utf8))
        let archive = try await fixture.storage.exportAllSessions()
        #expect {
            try other.storage.importSessions(from: archive)
        } throws: {
            $0.localizedDescription == "1 agent was imported. 1 couldn't be read."
        }
        #expect(other.storage.listing() == SessionListing(sessions: [session]))
    }

    @Test func testImport_ofADamagedArchive_changesNothing() throws {
        let folder = try fixture.addOldAgent(details: Data("{".utf8))
        let archive = try fixture.storage.archiveAsVersion3(folder)
        #expect(throws: SessionReadError.damagedDetails) {
            try other.storage.importSessions(from: archive)
        }
        #expect(other.storage.listing().count == 0)
    }
}

private struct Version3Session: Decodable {
    let id: UUID
    let name: String
    let environmentID: String
    let algorithmType: AlgorithmType
    let trainingConfig: TrainingConfig
    let trainingState: TrainingState
    let envSettings: [String: SettingValue]
    let savedAt: Date
    var observationVersion: Int?
    var activeTrainingSeconds: TimeInterval?
    var timingStartTimestep: Int?
}

extension SessionStorage {
    fileprivate func archiveAsVersion3(_ folder: SessionFolder) throws -> URL {
        try exportUnreadable(
            UnreadableSession(folder: folder, name: "Old export", reason: .damagedDetails))
    }
}
