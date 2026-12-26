import Foundation

struct HomeCloseAgent: Identifiable, Equatable {
    let session: SavedSession
    let goal: Double
    let remaining: Double
    let fraction: Double
    let averages: [RewardCurve.Point]

    var id: UUID { session.id }

    var remainingText: String {
        let points = remaining.scoreText
        return "\(points) \(points == "1" ? "point" : "points") to solved"
    }

    var percentText: String {
        min(fraction, 0.99).formatted(.percent.precision(.fractionLength(0)))
    }

    init?(session: SavedSession, goal: Double?) {
        let state = session.results
        guard let goal, let reward = state.meanReward, reward < goal else { return nil }
        let averages = state.rewardPreview
        guard averages.count > 1, let start = averages.map(\.value).min(), start < goal
        else { return nil }
        self.session = session
        self.goal = goal
        self.averages = averages
        remaining = goal - reward
        fraction = max(0, (reward - start) / (goal - start))
    }

    static func ranked(_ sessions: [SavedSession], goals: [String: Double]) -> [HomeCloseAgent] {
        Dictionary(grouping: sessions, by: \.environmentID)
            .compactMap { id, saved -> HomeCloseAgent? in
                let best = saved.max {
                    ($0.results.meanReward ?? -.infinity)
                        < ($1.results.meanReward ?? -.infinity)
                }
                return best.flatMap { HomeCloseAgent(session: $0, goal: goals[id]) }
            }
            .filter { $0.fraction >= 0.5 }
            .sorted { ($0.fraction, $0.session.savedAt) > ($1.fraction, $1.session.savedAt) }
    }
}
