import Foundation

struct HomeHeadline: Equatable {
    let title: String
    let detail: String
    var isLive = false

    static func firstRun(startingWith name: String) -> HomeHeadline {
        HomeHeadline(
            title: "Train your first agent", detail: "\(name) is a good place to start")
    }

    static func run(
        named name: String, state: TrainingState, goal: Double?, isCompiling: Bool = false
    ) -> HomeHeadline {
        let episode = state.episodeCount.formatted()
        switch state.status {
        case .completed:
            return HomeHeadline(
                title: isSolved(state.meanReward, goal: goal)
                    ? "\(name) is solved" : "\(name) is finished",
                detail: state.meanReward.map { "\($0.scoreText) average after \(episode) episodes" }
                    ?? "\(episode) episodes"
            )
        case .failed:
            return HomeHeadline(title: "\(name) stopped", detail: "Stopped by an error")
        case .idle, .training, .paused:
            let activity =
                if state.status == .paused {
                    "paused at episode \(episode)"
                } else if isCompiling {
                    "compiling…"
                } else {
                    "episode \(episode)"
                }
            return HomeHeadline(
                title: progressTitle(named: name, reward: state.meanReward, goal: goal),
                detail: "\(name), \(activity)",
                isLive: state.status == .training
            )
        }
    }

    static func agent(named name: String, session: SavedSession, goal: Double?, isBest: Bool)
        -> HomeHeadline
    {
        let state = session.trainingState
        guard let reward = state.meanReward else {
            return HomeHeadline(
                title: "\(name) is saved", detail: "\(state.currentTimestep.formatted()) steps")
        }
        let average = "\(reward.scoreText) average"
        if let goal, reward < goal {
            return HomeHeadline(
                title: progressTitle(named: name, reward: reward, goal: goal),
                detail: "\(name), \(average)")
        }
        return HomeHeadline(
            title: goal == nil ? "\(name) is ready to play" : "\(name) is solved",
            detail: "\(average)\(isBest ? ", best yet" : "")"
        )
    }

    private static func progressTitle(named name: String, reward: Double?, goal: Double?) -> String {
        guard let reward else { return "\(name) is learning" }
        guard let goal else { return "\(reward.scoreText) average reward" }
        guard reward < goal else { return "\(name) is solved" }
        let gap = (goal - reward).scoreText
        return "\(gap) \(gap == "1" ? "point" : "points") to solved"
    }

    private static func isSolved(_ reward: Double?, goal: Double?) -> Bool {
        guard let reward, let goal else { return false }
        return reward >= goal
    }
}

extension Double {
    var scoreText: String {
        formatted(.number.precision(.fractionLength(0...(abs(self) < 10 ? 2 : 1))))
    }
}
