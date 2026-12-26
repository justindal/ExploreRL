import Foundation
import Testing

@testable import ExploreRL

struct BlockedAgentTests {
    private let fixture = SessionStorageFixture()
    private let other = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test @MainActor func testBlockedAgent_stillListsRenamesExportsAndDeletes() throws {
        let session = blockedSession()
        let folder = try fixture.addAgent(session)
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()
        #expect(library.sessions == [session] && library.unreadableSessions.isEmpty)

        library.rename(sessionID: session.id, to: "Renamed")
        let renamed = try #require(library.sessions.first)
        #expect(renamed.name == "Renamed" && library.renameError == nil)
        #expect(SessionCompatibility.issue(with: renamed) == .olderEnvironment)

        let details = SessionDetailViewModel(storage: storage)
        details.load(renamed)
        #expect(details.history == SessionStorageFixture.state.history)

        let archive = try library.exportSession(renamed)
        #expect(try other.storage.importSessions(from: archive) == 1)
        let imported = try #require(other.storage.listSessions().first)
        #expect(imported == storage.listSessions().first)
        #expect(SessionCompatibility.issue(with: imported) == .olderEnvironment)

        library.delete(session: renamed)
        #expect(library.sessions.isEmpty && !folder.url.fileExists)
    }

    @Test @MainActor func testBlockedAgent_isRefusedBeforeItsCheckpointIsRead() async throws {
        let session = blockedSession()
        let train = TrainViewModel()
        train.envSettings[session.environmentID] = ["seed": .string("3")]
        await #expect(throws: SessionCompatibilityError.self) {
            try await train.loadSession(session)
        }
        #expect(train.envSettings[session.environmentID] == ["seed": .string("3")])
        let evaluation = EvaluateViewModel()
        await evaluation.loadSession(session, checkpointDirectory: fixture.root)
        #expect(evaluation.env == nil)
        #expect(evaluation.state.status.errorMessage
            == SessionCompatibilityIssue.olderEnvironment.message)
    }

    @Test func testCarRacing_savedWithoutAVersion_isKnownByItsMissingOptimizer() throws {
        let trained = try addCarRacingAgent(hasOptimizerState: true)
        let old = try addCarRacingAgent(hasOptimizerState: false)
        let sessions = Dictionary(
            uniqueKeysWithValues: storage.listSessions().map { ($0.id, $0) })
        #expect(sessions[trained]?.environmentVersion == nil)
        #expect(sessions[old]?.environmentVersion == 1)
        #expect(sessions[trained].flatMap(SessionCompatibility.issue) == nil)
        #expect(sessions[old].flatMap(SessionCompatibility.issue) == .olderEnvironment)
        #expect(try storage.rename(old, to: "Renamed").environmentVersion == 1)
    }

    @Test @MainActor func testHome_offersTheNewestAgentThatCanPlay() {
        let blocked = blockedSession()
        let playable = SessionStorageFixture.session()
        #expect(HomeViewModel.latest(in: [blocked, playable]) == playable)
        #expect(HomeViewModel.latest(in: [blocked]) == blocked)
        #expect(HomeViewModel.latest(in: []) == nil)
    }

    private func blockedSession() -> SavedSession {
        var session = SessionStorageFixture.session(name: "Old racer")
        session.environmentID = "CarRacingDiscrete"
        session.environmentVersion = 1
        return session
    }

    private func addCarRacingAgent(hasOptimizerState: Bool) throws -> UUID {
        var session = blockedSession()
        session.environmentVersion = nil
        let folder = try fixture.addAgent(session)
        if hasOptimizerState { try Data("state".utf8).write(to: folder.optimizerState) }
        return session.id
    }
}
