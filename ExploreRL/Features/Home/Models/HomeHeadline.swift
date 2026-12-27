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
            let average = state.meanReward.map { "\($0.scoreText) average" }
            if let average, state.isSolved(goal: goal) {
                return HomeHeadline(title: "\(name) is solved", detail: "Finished, \(average)")
            }
            if let stop = state.currentEarlyStop {
                return HomeHeadline(title: "\(name) stopped early", detail: stop.summary)
            }
            return HomeHeadline(
                title: "\(name) is finished",
                detail: [average, "\(episode) episodes"].compactMap(\.self).joined(separator: ", ")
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
                title: progressTitle(
                    named: name, reward: state.meanReward, goal: goal,
                    isSolved: state.isSolved(goal: goal)),
                detail: "\(name), \(activity)",
                isLive: state.status == .training
            )
        }
    }

    static func agent(named name: String, session: SavedSession, goal: Double?, isBest: Bool)
        -> HomeHeadline
    {
        let state = session.results
        guard let reward = state.meanReward else {
            return HomeHeadline(
                title: "\(name) is saved", detail: "\(state.currentTimestep.formatted()) steps")
        }
        let average = "\(reward.scoreText) average"
        if let goal, reward < goal {
            return HomeHeadline(
                title: progressTitle(named: name, reward: reward, goal: goal, isSolved: false),
                detail: "\(name), \(average)")
        }
        return HomeHeadline(
            title: state.isSolved(goal: goal) ? "\(name) is solved" : "\(name) is ready to play",
            detail: "\(average)\(isBest ? ", best yet" : "")"
        )
    }

    private static func progressTitle(
        named name: String, reward: Double?, goal: Double?, isSolved: Bool
    ) -> String {
        guard let reward else { return "\(name) is learning" }
        if isSolved { return "\(name) is solved" }
        guard let goal, reward < goal else { return "\(reward.scoreText) average reward" }
        let gap = (goal - reward).scoreText
        return "\(gap) \(gap == "1" ? "point" : "points") to solved"
    }
}

extension Double {
    var scoreText: String {
        formatted(.number.precision(.fractionLength(0...(abs(self) < 10 ? 2 : 1))))
    }
}
