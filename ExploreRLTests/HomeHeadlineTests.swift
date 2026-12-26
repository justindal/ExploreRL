import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

struct HomeHeadlineTests {
    @Test func liveRunShowsThePointsLeft() {
        let headline = HomeHeadline.run(
            named: "Lunar Lander", state: state(.training, reward: 184.2), goal: 200)
        #expect(headline.title == "\(15.8.scoreText) points to solved")
        #expect(headline.detail == "Lunar Lander, episode 312")
        #expect(headline.isLive)
    }

    @Test func runWithoutAGoalShowsTheAverage() {
        let headline = HomeHeadline.run(
            named: "Snake", state: state(.paused, reward: 12), goal: nil)
        #expect(headline.title == "12 average reward")
        #expect(headline.detail == "Snake, paused at episode 312")
        #expect(!headline.isLive)
    }

    @Test func compilingReplacesTheEpisode() {
        let headline = HomeHeadline.run(
            named: "Snake", state: state(.training, reward: 12), goal: nil, isCompiling: true)
        #expect(headline.detail == "Snake, compiling…")
        #expect(headline.isLive)
    }

    @Test func finishedRunIsSolvedOnlyAtTheGoal() {
        let solved = HomeHeadline.run(
            named: "CartPole", state: state(.completed, reward: 475), goal: 475)
        let unsolved = HomeHeadline.run(
            named: "CartPole", state: state(.completed, reward: 474), goal: 475)
        #expect(solved.title == "CartPole is solved")
        #expect(solved.detail == "Finished, 475 average")
        #expect(unsolved.title == "CartPole is finished")
        #expect(unsolved.detail == "474 average, 312 episodes")
    }

    @Test func suggestionSkipsTrainedEnvironmentsAndTheirAliases() async {
        let specs = await Gymnazo.registry().values.sorted { $0.id < $1.id }
        let first = HomeSuggestion.next(in: specs, excluding: [])
        #expect(first?.title == "Cart Pole")
        for spec in specs where spec.title == first?.title {
            let next = HomeSuggestion.next(in: specs, excluding: [spec.id])
            #expect(next?.title != first?.title)
        }
    }

    @Test func aFewLuckyEpisodesAreNotSolved() {
        let headline = HomeHeadline.run(
            named: "Frozen Lake", state: state(.training, reward: 1, episodes: 3), goal: 0.7)
        #expect(headline.title == "1 average reward")
    }

    private func state(
        _ status: TrainingStatus, reward: Double, episodes: Int = 312
    ) -> TrainingState {
        var state = TrainingState()
        state.status = status
        state.meanReward = reward
        state.episodeCount = episodes
        return state
    }
}
