import Foundation

struct HomeCloseAgent: Identifiable, Equatable {
    let session: SavedSession
    let goal: Double
    let remaining: Double
    let fraction: Double

    var id: UUID { session.id }

    init?(session: SavedSession, goal: Double?) {
        guard let goal, let reward = session.trainingState.meanReward, reward < goal else {
            return nil
        }
        let curve = RewardCurve(
            steps: session.trainingState.rewardStepHistory,
            rewards: session.trainingState.rewardHistory)
        guard let start = curve.average.map(\.value).min(), start < goal else { return nil }
        self.session = session
        self.goal = goal
        remaining = goal - reward
        fraction = max(0, (reward - start) / (goal - start))
    }

    static func closest(in sessions: [SavedSession], goal: (String) -> Double?) -> HomeCloseAgent? {
        Dictionary(grouping: sessions, by: \.environmentID).values
            .compactMap { group -> HomeCloseAgent? in
                guard let best = group.max(by: { $0.reward < $1.reward }) else { return nil }
                return HomeCloseAgent(session: best, goal: goal(best.environmentID))
            }
            .filter { $0.fraction >= 0.5 }
            .max { $0.fraction < $1.fraction }
    }
}

extension SavedSession {
    fileprivate var reward: Double { trainingState.meanReward ?? -.infinity }
}
