import Foundation

nonisolated struct ComparisonCurve: Equatable, Sendable {
    let points: [RewardCurve.Point]
    let isDamaged: Bool

    init(points: [RewardCurve.Point], isDamaged: Bool = false) {
        self.points = points
        self.isDamaged = isDamaged
    }

    init(_ history: TrainingHistory) {
        let rewards = history[.reward]
        self.init(points: RewardCurve(steps: rewards.steps, rewards: rewards.values).average)
    }

    /// The average nearest to `step`, or `nil` before the first episode and after the run's end.
    func point(near step: Int) -> RewardCurve.Point? {
        guard let first = points.first, let last = points.last,
            (first.step...max(first.step, last.step)).contains(step)
        else { return nil }
        return points.min { abs($0.step - step) < abs($1.step - step) }
    }
}

nonisolated struct ComparisonScale: Equatable {
    let steps: ClosedRange<Double>
    let rewards: ClosedRange<Double>

    init(_ curves: AgentPair<ComparisonCurve>) {
        let points = curves.first.points + curves.second.points
        let last = Double(points.map(\.step).max() ?? 0)
        steps = 0...max(1, last)
        guard let low = points.map(\.value).min(), let high = points.map(\.value).max() else {
            rewards = 0...1
            return
        }
        rewards = ChartScale.values(covering: low, high)
    }
}

nonisolated extension SessionStorage {
    /// Reads an agent's rewards once and smooths them.
    ///
    /// When the chart file is damaged, the curve is the short one kept with the agent's details.
    @concurrent
    func comparisonCurve(for agent: SavedSession) async -> ComparisonCurve {
        do {
            return ComparisonCurve(try history(in: folder(for: agent.id)))
        } catch {
            return ComparisonCurve(points: agent.results.rewardPreview, isDamaged: true)
        }
    }
}
