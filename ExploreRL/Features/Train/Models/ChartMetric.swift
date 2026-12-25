import Foundation

enum ChartMetric: String, CaseIterable, Identifiable {
    case reward
    case length
    case exploration
    case loss
    case actorLoss
    case criticLoss
    case entropyCoef
    case tdError
    case qValue
    case learningRate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reward: "Reward"
        case .length: "Episode length"
        case .exploration: "Exploration"
        case .loss: "Loss"
        case .actorLoss: "Actor loss"
        case .criticLoss: "Critic loss"
        case .entropyCoef: "Entropy"
        case .tdError: "TD error"
        case .qValue: "Q-value"
        case .learningRate: "Learning rate"
        }
    }

    var explanation: String {
        switch self {
        case .reward: "The total reward the agent earned in each episode. Higher is better."
        case .length: "How many steps each episode lasted."
        case .exploration: "How often the agent tries a random action instead of the one it thinks is best."
        case .loss: "How far the network's predictions were from their targets in each update."
        case .actorLoss: "The loss of the network that picks actions. Its sign and size matter less than sudden jumps."
        case .criticLoss: "How far the critic's estimate of future reward was from its target."
        case .entropyCoef: "How strongly the agent is rewarded for keeping its actions varied."
        case .tdError: "The gap between the expected reward and what happened. It usually shrinks as the agent learns."
        case .qValue: "The future reward the agent expects from its actions."
        case .learningRate: "The size of each update to the network."
        }
    }

    var showsAverage: Bool {
        switch self {
        case .exploration, .entropyCoef, .learningRate: false
        default: true
        }
    }

    var scaleMode: TrainingChartScaleMode {
        switch self {
        case .exploration: .fixed(0...1)
        case .loss, .actorLoss, .criticLoss, .tdError, .qValue: .percentile(lower: 0.02, upper: 0.98)
        default: .automatic
        }
    }

    func series(in state: TrainingState) -> (steps: [Int], values: [Double]) {
        switch self {
        case .reward: (state.rewardStepHistory, state.rewardHistory)
        case .length: (state.episodeLengthStepHistory, state.episodeLengthHistory)
        case .exploration: (state.explorationRateStepHistory, state.explorationRateHistory)
        case .loss: (state.lossStepHistory, state.lossHistory)
        case .actorLoss: (state.actorLossStepHistory, state.actorLossHistory)
        case .criticLoss: (state.criticLossStepHistory, state.criticLossHistory)
        case .entropyCoef: (state.entropyCoefStepHistory, state.entropyCoefHistory)
        case .tdError: (state.tdErrorStepHistory, state.tdErrorHistory)
        case .qValue: (state.qValueStepHistory, state.qValueHistory)
        case .learningRate: (state.learningRateStepHistory, state.learningRateHistory)
        }
    }

    func points(in state: TrainingState) -> [TrainingChartPoint] {
        let series = series(in: state)
        let points = zip(series.steps, series.values).map { TrainingChartPoint(step: $0, value: $1) }
        let isSorted = zip(points, points.dropFirst()).allSatisfy { $0.step <= $1.step }
        return isSorted ? points : points.sorted { ($0.step, $0.value) < ($1.step, $1.value) }
    }

    static func available(in state: TrainingState) -> [ChartMetric] {
        allCases.filter { metric in
            metric == .loss ? state.hasDistinctLossSeries : !metric.series(in: state).values.isEmpty
        }
    }

    static func formatted(_ value: Double) -> String {
        let size = abs(value)
        if size > 0, size < 0.01 {
            let number = FloatingPointFormatStyle<Double>().precision(.significantDigits(1...2))
            return value.formatted(size < 0.0001 ? number.notation(.scientific) : number)
        }
        if size >= 10_000 {
            return value.formatted(.number.notation(.compactName).precision(.significantDigits(3)))
        }
        return value.formatted(.number.precision(.fractionLength(size < 10 ? 0...3 : 0...1)))
    }
}

extension TrainingState {
    fileprivate var hasDistinctLossSeries: Bool {
        guard !lossHistory.isEmpty else { return false }
        guard lossHistory.count == criticLossHistory.count, lossStepHistory == criticLossStepHistory
        else { return true }
        return !zip(lossHistory, criticLossHistory).allSatisfy {
            abs($0 - $1) <= 1e-6 * max(1, abs($0), abs($1))
        }
    }
}
