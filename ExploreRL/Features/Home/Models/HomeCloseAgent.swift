import Foundation

struct HomeCloseAgent: Identifiable, Equatable {
    let session: SavedSession
    let goal: Double
    let remaining: Double
    let fraction: Double
    let curve: RewardCurve

    var id: UUID { session.id }

    var remainingText: String {
        let points = remaining.scoreText
        return "\(points) \(points == "1" ? "point" : "points") to solved"
    }

    var percentText: String {
        min(fraction, 0.99).formatted(.percent.precision(.fractionLength(0)))
    }

    init?(session: SavedSession, goal: Double?) {
        let state = session.trainingState
        guard let goal, let reward = state.meanReward, reward < goal else { return nil }
        let curve = RewardCurve(
            steps: state.rewardStepHistory, rewards: state.rewardHistory, maximumPoints: 60)
        guard curve.average.count > 1, let start = curve.average.map(\.value).min(), start < goal
        else { return nil }
        self.session = session
        self.goal = goal
        self.curve = curve
        remaining = goal - reward
        fraction = max(0, (reward - start) / (goal - start))
    }

    static func ranked(_ sessions: [SavedSession], goals: [String: Double]) -> [HomeCloseAgent] {
        Dictionary(grouping: sessions, by: \.environmentID)
            .compactMap { id, saved -> HomeCloseAgent? in
                let best = saved.max {
                    ($0.trainingState.meanReward ?? -.infinity)
                        < ($1.trainingState.meanReward ?? -.infinity)
                }
                return best.flatMap { HomeCloseAgent(session: $0, goal: goals[id]) }
            }
            .filter { $0.fraction >= 0.5 }
            .sorted { ($0.fraction, $0.session.savedAt) > ($1.fraction, $1.session.savedAt) }
    }
}
