import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

struct SessionCompatibilityTests {
    @Test func testIssue_whenTheEnvironmentChanged() {
        #expect(issue(environment: "CarRacing", version: 1) == .olderEnvironment)
        #expect(issue(environment: "CarRacing", version: 2) == nil)
        #expect(issue(environment: "CarRacing", version: 3) == .newerApp)
        #expect(issue(environment: "CartPole", version: 1) == nil)
        #expect(issue(environment: "CartPole", version: 2) == .newerApp)
    }

    @Test func testIssue_whenVersionsAreUnknownOrOnlyTheReleaseIsNewer_allowsTheAgent() throws {
        #expect(issue(environment: "CarRacing", version: nil) == nil)
        var session = SessionStorageFixture.session()
        session.environmentVersion = nil
        session.appVersion = nil
        session.gymnazoVersion = nil
        try SessionCompatibility.validate(session)
        session.appVersion = "99.0"
        session.gymnazoVersion = "99.0.0"
        try SessionCompatibility.validate(session)
    }

    @Test func testMetroRun_carriesOnFromItsObservationVersion() {
        let id = MetroRunnerSettings.id
        #expect(EnvironmentVersion.current(for: id) == MetroRunnerObservation.version)
        #expect(issue(environment: id, version: nil, observation: 5) == nil)
        #expect(issue(environment: id, version: nil, observation: 4) == .olderEnvironment)
        #expect(issue(environment: id, version: nil, observation: nil) == .olderEnvironment)
        #expect(issue(environment: id, version: nil, observation: 6) == .newerApp)
        #expect(issue(environment: id, version: 5, observation: 5) == nil)
    }

    @Test func testMessages_sayWhatToDo() {
        #expect(SessionCompatibilityIssue.newerApp.message == "Update ExploreRL to open this agent.")
        #expect(SessionReadError.newerVersion.localizedDescription
            == "Update ExploreRL to open this agent.")
        #expect(SessionCompatibilityIssue.olderEnvironment.message.contains("older version"))
        #expect(SessionCompatibilityIssue.damagedFiles.message.contains("missing or damaged"))
        var session = SessionStorageFixture.session()
        session.environmentVersion = 9
        #expect {
            try SessionCompatibility.validate(session)
        } throws: {
            $0.localizedDescription == "Update ExploreRL to open this agent."
        }
    }

    @Test func testExplain_namesTheCauseAndKeepsTheOriginalError() throws {
        let mismatch = PersistenceError.invalidCheckpoint("shape")
        let damage = CocoaError(.fileReadCorruptFile)
        #expect(cause(of: mismatch, app: "99.0") == .newerApp)
        #expect(cause(of: damage, gymnazo: "0.100.0") == .newerApp)
        #expect(cause(of: mismatch, gymnazo: nil) == .olderEnvironment)
        #expect(cause(of: mismatch, gymnazo: "0.9.0") == .olderEnvironment)
        #expect(cause(of: mismatch) == .damagedFiles)
        #expect(cause(of: damage, gymnazo: nil) == .damagedFiles)
        #expect(cause(of: PersistenceError.missingFile("x"), gymnazo: nil) == .damagedFiles)
        #expect(cause(of: GymnazoError.unregisteredEnvironment(id: "New")) == .newerApp)

        let explained = SessionCompatibility.explain(
            mismatch, loading: SessionStorageFixture.session())
        let error = try #require(explained as? SessionCompatibilityError)
        #expect(error.underlyingError is PersistenceError)
    }

    @Test func testExplain_leavesOtherErrorsAlone() {
        #expect(cause(of: CancellationError()) == nil)
        #expect(cause(of: GymnazoError.unsupportedPlatform("Simulator")) == nil)
        #expect(cause(of: GymnazoError.invalidConfiguration("batchSize")) == nil)
    }

    private func issue(
        environment: String, version: Int?, observation: Int? = nil
    ) -> SessionCompatibilityIssue? {
        var session = SessionStorageFixture.session()
        session.environmentID = environment
        session.environmentVersion = version
        session.observationVersion = observation
        return SessionCompatibility.issue(with: session)
    }

    private func cause(
        of error: any Error, app: String? = AppRelease.version,
        gymnazo: String? = GymnazoRelease.version
    ) -> SessionCompatibilityIssue? {
        var session = SessionStorageFixture.session()
        session.appVersion = app
        session.gymnazoVersion = gymnazo
        let explained = SessionCompatibility.explain(error, loading: session)
        return (explained as? SessionCompatibilityError)?.issue
    }
}
