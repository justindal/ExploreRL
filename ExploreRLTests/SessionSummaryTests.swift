import Foundation
import Testing

@testable import ExploreRL

struct SessionSummaryTests {
    @Test func rewardsKeepUsefulDigits() {
        #expect(0.74.rewardText == 0.74.formatted())
        #expect(500.0.rewardText == 500.formatted())
        #expect(184.23.rewardText == 184.2.formatted())
    }

    @Test func goalShowsRemainingPoints() {
        let agent = session(reward: 184.2)
        #expect(agent.goalDescription(200) == "\(15.8.formatted()) points to solved")
        #expect(agent.goalDescription(184) == "Solved")
        #expect(session(reward: 184.2, episodes: 99).goalDescription(184) == nil)
        #expect(agent.goalDescription(nil) == nil)
        #expect(session(reward: nil).goalDescription(200) == nil)
    }

    @Test func savedDateNamesRecentDays() throws {
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        let earlier = Date(timeIntervalSince1970: 0)
        #expect(session().savedDescription().hasPrefix("saved today at "))
        #expect(session(savedAt: yesterday).savedDescription().hasPrefix("saved yesterday at "))
        #expect(
            session(savedAt: earlier).savedDescription()
                == "saved \(earlier.formatted(date: .abbreviated, time: .omitted))")
    }

    @Test(arguments: AlgorithmType.allCases)
    func keySettingsIncludeLearningRate(algorithm: AlgorithmType) {
        let agent = session(algorithm: algorithm)
        #expect(agent.keySettings.first?.title == "Learning rate")
        #expect(Set(agent.hyperparameters.map(\.id)).count == agent.hyperparameters.count)
    }

    @Test func environmentFactsHideInternalAndEmptySettings() {
        let agent = session(settings: [
            "_internal": .string("hidden"), "seed": .string(""), "map_name": .string("4x4"),
        ])
        #expect(agent.environmentFacts == [SessionFact("Map Name", "4x4")])
    }

    private func session(
        reward: Double? = 1, episodes: Int = 100, algorithm: AlgorithmType = .dqn,
        settings: [String: SettingValue] = [:], savedAt: Date = Date()
    ) -> SavedSession {
        var state = TrainingState()
        state.meanReward = reward
        state.episodeCount = episodes
        return SavedSession(
            id: UUID(), name: "Agent", environmentID: "LunarLander", algorithmType: algorithm,
            trainingConfig: TrainingConfig(), results: state.results, envSettings: settings,
            savedAt: savedAt)
    }
}
