import Foundation
import Testing

@testable import ExploreRL

@MainActor
struct LibrarySyncViewModelTests {
    private let fixture = SessionStorageFixture()
    private let suite = "LibrarySyncViewModelTests-\(UUID().uuidString)"

    private func model() throws -> LibrarySyncViewModel {
        LibrarySyncViewModel(
            storage: fixture.storage, defaults: try #require(UserDefaults(suiteName: suite)))
    }

    @Test func testSync_isOffUntilSomeoneTurnsItOn() async throws {
        let sync = try model()
        sync.start()
        await sync.refresh()
        #expect(!sync.isOn && sync.showsInvite)
        #expect(!fixture.storage.syncDirectory.fileExists)
    }

    @Test func testInvite_whenAnswered_staysAway() throws {
        try model().answerInvite()
        #expect(try !model().showsInvite)
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    @Test func testProblem_isOnlyShownWhenSomethingIsWrong() {
        for status in [LibrarySyncState.Status.off, .working, .upToDate] {
            #expect(LibrarySyncState(status: status).problem == nil)
        }
        for status in [
            LibrarySyncState.Status.signedOut, .otherAccount, .iCloudFull, .copiesDeleted,
            .failed("reason"),
        ] {
            #expect(LibrarySyncState(status: status).problem != nil)
        }
    }

    @Test func testFullICloud_saysHowManyAgentsWait() {
        let one = LibrarySyncState(status: .iCloudFull, notUploaded: [UUID()])
        let two = LibrarySyncState(status: .iCloudFull, notUploaded: [UUID(), UUID()])
        #expect(one.problem?.contains("1 agent has") == true)
        #expect(two.problem?.contains("2 agents have") == true)
    }
}
