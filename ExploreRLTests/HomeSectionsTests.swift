import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

struct HomeSectionsTests {
    @Test func closestAgentComesFirst() {
        let ranked = HomeCloseAgent.ranked(
            [
                session("LunarLander", from: -200, to: 100),
                session("CartPole", from: 0, to: 450),
                session("CartPole", from: 0, to: 300),
            ], goals: ["LunarLander": 200, "CartPole": 475])
        #expect(ranked.map(\.session.environmentID) == ["CartPole", "LunarLander"])
        #expect(ranked.first?.remaining == 25)
        #expect(ranked.first?.remainingText == "25 points to solved")
    }

    @Test func solvedFarAndGoallessAgentsAreNotClose() {
        let ranked = HomeCloseAgent.ranked(
            [
                session("CartPole", from: 0, to: 480), session("LunarLander", from: -200, to: -150),
                session("Snake", from: 0, to: 12),
            ], goals: ["CartPole": 475, "LunarLander": 200])
        #expect(ranked.isEmpty)
    }

    @Test func aSolvedEnvironmentIgnoresItsWeakerAgents() {
        let ranked = HomeCloseAgent.ranked(
            [session("CartPole", from: 0, to: 480), session("CartPole", from: 0, to: 450)],
            goals: ["CartPole": 475])
        #expect(ranked.isEmpty)
    }

    @Test func percentNeverReadsAsSolved() throws {
        let agent = try #require(
            HomeCloseAgent(session: session("CartPole", from: 0, to: 474.9), goal: 475))
        #expect(agent.percentText == 0.99.formatted(.percent.precision(.fractionLength(0))))
    }

    @Test func collectionCountsTrainedAndSolvedOnce() async {
        let specs = await Gymnazo.registry().values.sorted { $0.id < $1.id }
        let collection = HomeCollection(
            specs: specs,
            sessions: [
                session("FrozenLake", from: 0, to: 0.9), session("FrozenLake", from: 0, to: 0.1),
                session("Snake", from: 0, to: 12), session("Missing", from: 0, to: 1),
            ])
        #expect(collection.trainedCount == 2)
        #expect(collection.solvedCount == 1)
        #expect(Set(collection.entries.map(\.title)).count == collection.entries.count)
    }

    @Test func versionedAgentsCountForTheirEnvironment() async {
        let specs = await Gymnazo.registry().values.sorted { $0.id < $1.id }
        let collection = HomeCollection(
            specs: specs, sessions: [session("CartPole-v1", from: 0, to: 480)])
        #expect(collection.entries.first { $0.id == "CartPole" }?.progress == .solved)
    }

    @Test(arguments: AlgorithmType.allCases)
    func lessonsStartWithTheLatestAlgorithm(algorithm: AlgorithmType) {
        let lessons = HomeLesson.picks(
            for: session("CartPole", from: 0, to: 1, algorithm: algorithm),
            titles: ["CartPole": "Cart Pole"])
        #expect(lessons.first?.item.title == algorithm.rawValue)
        #expect(lessons.first?.reason == "It trained your Cart Pole agent")
        #expect(lessons.count == 4)
        #expect(Set(lessons.map(\.id)).count == 4)
    }

    @Test func lessonsWithoutAgentsCoverTheBasics() {
        let lessons = HomeLesson.picks(for: nil, titles: [:])
        #expect(lessons.map(\.item) == [.rlLoop, .returns, .exploration])
    }

    private func session(
        _ id: String, from start: Double, to end: Double, algorithm: AlgorithmType = .dqn
    ) -> SavedSession {
        var state = TrainingState()
        state.meanReward = end
        state.episodeCount = 100
        state.rewardHistory = [start, end]
        state.rewardStepHistory = [100, 200]
        return SavedSession(
            id: UUID(), name: id, environmentID: id, algorithmType: algorithm,
            trainingConfig: TrainingConfig(), results: state.results, envSettings: [:], savedAt: .now)
    }
}
