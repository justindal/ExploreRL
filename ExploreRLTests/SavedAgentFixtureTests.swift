import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct SavedAgentFixtureTests {
    private let fixture = SessionStorageFixture()

    @Test(arguments: AlgorithmType.allCases, ["0.19.0", "3.0"])
    func testSavedAgent_loadsAndPlaysAnEpisode(
        algorithm: AlgorithmType, release: String
    ) async throws {
        let session = try importAgent("\(algorithm.rawValue) from \(release)")
        #expect(session.algorithmType == algorithm)
        #expect(session.gymnazoVersion == (release == "3.0" ? nil : release))
        #expect(SessionCompatibility.issue(with: session) == nil)

        let evaluation = await evaluate(session)
        try #require(evaluation.env != nil)
        evaluation.state.renderEnabled = false
        evaluation.state.totalEpisodes = 1
        evaluation.startEvaluation()
        let deadline = ContinuousClock.now.advanced(by: .seconds(30))
        while evaluation.state.status == .running, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(evaluation.state.status == .completed)
        #expect(evaluation.state.episodeRewards.count == 1)
        await evaluation.finishEvaluation()
    }

    @Test func testAgentThatNoLongerFits_saysItIsFromAnOlderVersion() async throws {
        let session = try importAgent("FrozenLake DQN from 3.0")
        #expect(await failure(of: session) == .olderEnvironment)
    }

    @Test(arguments: ["policy.safetensors", "metadata.json"], [true, false])
    func testDamagedCheckpoint_saysSo(file: String, isMissing: Bool) async throws {
        let session = try importAgent("PPO from 0.19.0")
        let url = checkpoint(of: session).appending(path: file)
        if isMissing {
            try FileManager.default.removeItem(at: url)
        } else {
            try Data(contentsOf: url).prefix(40).write(to: url)
        }
        #expect(await failure(of: session) == .damagedFiles)
    }

    private func failure(of session: SavedSession) async -> SessionCompatibilityIssue? {
        let evaluation = await evaluate(session)
        let message = evaluation.state.status.errorMessage
        return [.newerApp, .olderEnvironment, .damagedFiles].first { $0.message == message }
    }

    private func evaluate(_ session: SavedSession) async -> EvaluateViewModel {
        let evaluation = EvaluateViewModel()
        await evaluation.loadSession(session, checkpointDirectory: checkpoint(of: session))
        return evaluation
    }

    private func checkpoint(of session: SavedSession) -> URL {
        fixture.storage.checkpointDirectory(for: session.id)
    }

    private func importAgent(_ name: String) throws -> SavedSession {
        let url = Bundle(for: SessionStorageFixture.self)
            .url(forResource: name, withExtension: "xrlsession")
        #expect(try fixture.storage.importSessions(from: #require(url)) == 1)
        return try #require(fixture.storage.listSessions().first)
    }
}
