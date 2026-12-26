import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

@MainActor
struct SolvedTests {
    @Test func solvedNeedsTheGoalOverAHundredEpisodes() {
        #expect(SolvedRule.isMet(averageReward: 475, episodeCount: 100, goal: 475))
        #expect(!SolvedRule.isMet(averageReward: 474.9, episodeCount: 100, goal: 475))
        #expect(!SolvedRule.isMet(averageReward: 500, episodeCount: 99, goal: 475))
        #expect(!SolvedRule.isMet(averageReward: 500, episodeCount: 100, goal: nil))
        #expect(!SolvedRule.isMet(averageReward: nil, episodeCount: 100, goal: 475))
    }

    @Test func runLosesItsMarkWhenTheAverageDrops() async {
        let vm = TrainViewModel()
        await vm.loadEnv(id: "CartPole")
        vm.updateTrainingState(for: "CartPole") { state in
            for step in 1...100 { state.recordEpisode(reward: 500, length: 500, timestep: step) }
        }
        #expect(vm.isSolved("CartPole"))
        #expect(vm.hasSolution(for: "CartPole"))
        vm.updateTrainingState(for: "CartPole") { state in
            for step in 101...150 { state.recordEpisode(reward: 10, length: 10, timestep: step) }
        }
        #expect(!vm.isSolved("CartPole"))
    }

    @Test func bestSolvedAgentRepresentsItsEnvironment() async {
        let specs = await Array(Gymnazo.registry().values)
        let best = session("CartPole", average: 498)
        let agents = [
            session("CartPole", average: 480), best, session("CartPole", average: 300),
            session("LunarLander", average: 150), session("Snake", average: 40),
        ].solvedAgents(in: specs)
        #expect(agents["CartPole"] == best)
        #expect(agents["LunarLander"] == nil)
        #expect(agents["Snake"] == nil)
    }

    @Test func versionedAgentSolvesTheListedEnvironment() async {
        let specs = await Array(Gymnazo.registry().values)
        let agent = session("CartPole-v1", average: 480)
        #expect([agent].solvedAgents(in: specs)["CartPole"] == agent)
    }

    @Test func savedAgentMarksItsEnvironmentAndRecentRunsDoNot() async throws {
        let fixture = SessionStorageFixture()
        let vm = TrainViewModel(storage: fixture.storage)
        var run = session("CartPole", average: 500)
        run.origin = .autosaved
        try fixture.addAgent(run)
        await vm.refreshSavedAgents()
        #expect(!vm.hasSolution(for: "CartPole"))

        let agent = session("CartPole", average: 490)
        try fixture.addAgent(agent)
        await vm.refreshSavedAgents()
        #expect(vm.solvedAgents["CartPole"]?.id == agent.id)
        #expect(vm.savedBestRewards["CartPole"] == 500)

        try fixture.storage.delete(sessionID: agent.id)
        await vm.refreshSavedAgents()
        #expect(!vm.hasSolution(for: "CartPole"))
    }

    private func session(_ id: String, average: Double) -> SavedSession {
        var state = TrainingState()
        state.meanReward = average
        state.episodeCount = 200
        state.rewardHistory = [0, 500]
        state.rewardStepHistory = [100, 200]
        return SavedSession(
            id: UUID(), name: id, environmentID: id, algorithmType: .dqn,
            trainingConfig: TrainingConfig(), results: state.results, envSettings: [:],
            savedAt: Date(timeIntervalSince1970: 1_797_000_000))
    }
}
