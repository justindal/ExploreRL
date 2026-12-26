import Foundation

struct SettingCurve: Equatable {
    struct Point: Identifiable, Equatable {
        let position: Double
        let value: Double

        var id: Double { position }
    }

    struct Mark: Identifiable, Equatable {
        let point: Point
        let value: String
        let position: String

        var id: Double { point.position }
    }

    let points: [Point]
    let marks: [Mark]
    let length: Double
    let lengthTitle: String

    var top: Double { max(points.map(\.value).max() ?? 1, .leastNonzeroMagnitude) }
}

extension SettingCurve {
    static func exploration(for config: TrainingConfig) -> SettingCurve? {
        switch config.algorithm {
        case .dqn: linearExploration(for: config)
        case .qLearning, .sarsa: decayingExploration(for: config.tabular)
        case .ppo, .sac, .td3: nil
        }
    }

    static func learningRate(
        steps: Int, value: (_ progress: Double) -> Double
    ) -> SettingCurve {
        let length = Double(steps)
        let points = (0...120).map { index in
            let progress = Double(index) / 120
            return Point(position: progress * length, value: value(progress))
        }
        let marks = [points.first, points.last].compactMap { $0 }.map { point in
            Mark(
                point: point,
                value: SettingNumberStyle.plain.text(point.value.rounded(toSignificantDigits: 2)),
                position: "")
        }
        return SettingCurve(
            points: points, marks: marks, length: length, lengthTitle: "\(steps.formatted()) steps")
    }

    private static func linearExploration(for config: TrainingConfig) -> SettingCurve {
        let length = Double(config.totalTimesteps)
        let end = min(length, max(0, config.dqn.explorationFraction * length))
        let percent = SettingNumberStyle.percent
        let first = Point(position: 0, value: config.dqn.explorationInitialEps)
        let last = Point(position: end, value: config.dqn.explorationFinalEps)
        return SettingCurve(
            points: [first, last]
                + (end < length ? [Point(position: length, value: last.value)] : []),
            marks: [
                Mark(point: first, value: percent.text(first.value), position: "Start"),
                Mark(
                    point: last, value: percent.text(last.value),
                    position: end < length ? Int(end.rounded()).formatted() : ""),
            ],
            length: length, lengthTitle: "\(config.totalTimesteps.formatted()) steps")
    }

    private static func decayingExploration(for tabular: TabularHyperparameters) -> SettingCurve? {
        let (start, end, decay) = (tabular.epsilon, tabular.minEpsilon, tabular.epsilonDecay)
        guard start > end, decay > 0, decay < 1 else { return nil }
        let reached = min(1_000_000, ceil(log(max(end, start * 0.01) / start) / log(decay)))
        let length = max(1, (reached * 1.4).rounded())
        let points = (0...120).map { index in
            let episode = Double(index) / 120 * length
            return Point(position: episode, value: max(end, start * pow(decay, episode)))
        }
        let percent = SettingNumberStyle.percent
        let last = Point(position: reached, value: max(end, start * pow(decay, reached)))
        return SettingCurve(
            points: points,
            marks: [
                Mark(point: points[0], value: percent.text(start), position: "Start"),
                Mark(
                    point: last, value: percent.text(last.value.rounded(toSignificantDigits: 2)),
                    position: Int(reached).formatted()),
            ],
            length: length, lengthTitle: "\(Int(length).formatted()) episodes")
    }
}
