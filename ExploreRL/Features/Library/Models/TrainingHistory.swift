import Foundation

nonisolated struct TrainingHistory: Equatable, Sendable {
    enum Metric: String, CaseIterable, Sendable {
        case reward
        case episodeLength
        case explorationRate
        case loss
        case actorLoss
        case criticLoss
        case entropyCoef
        case tdError
        case qValue
        case learningRate
    }

    struct Series: Equatable, Sendable {
        let steps: [Int]
        let values: [Double]

        init(steps: [Int] = [], values: [Double] = []) {
            guard steps.count != values.count || !values.allSatisfy(\.isFinite) else {
                self.steps = steps
                self.values = values
                return
            }
            let points = zip(steps, values).filter { $0.1.isFinite }
            self.steps = points.map(\.0)
            self.values = points.map(\.1)
        }
    }

    private var series: [Metric: Series] = [:]

    var isEmpty: Bool { series.isEmpty }

    subscript(metric: Metric) -> Series {
        get { series[metric] ?? Series() }
        set { series[metric] = newValue.values.isEmpty ? nil : newValue }
    }
}

nonisolated extension TrainingState {
    var history: TrainingHistory {
        get {
            var history = TrainingHistory()
            for metric in TrainingHistory.Metric.allCases {
                let paths = Self.historyPaths(for: metric)
                history[metric] = .init(steps: self[keyPath: paths.steps], values: self[keyPath: paths.values])
            }
            return history
        }
        set {
            for metric in TrainingHistory.Metric.allCases {
                let paths = Self.historyPaths(for: metric)
                self[keyPath: paths.steps] = newValue[metric].steps
                self[keyPath: paths.values] = newValue[metric].values
            }
        }
    }

    private static func historyPaths(
        for metric: TrainingHistory.Metric
    ) -> (steps: WritableKeyPath<Self, [Int]>, values: WritableKeyPath<Self, [Double]>) {
        switch metric {
        case .reward: (\.rewardStepHistory, \.rewardHistory)
        case .episodeLength: (\.episodeLengthStepHistory, \.episodeLengthHistory)
        case .explorationRate: (\.explorationRateStepHistory, \.explorationRateHistory)
        case .loss: (\.lossStepHistory, \.lossHistory)
        case .actorLoss: (\.actorLossStepHistory, \.actorLossHistory)
        case .criticLoss: (\.criticLossStepHistory, \.criticLossHistory)
        case .entropyCoef: (\.entropyCoefStepHistory, \.entropyCoefHistory)
        case .tdError: (\.tdErrorStepHistory, \.tdErrorHistory)
        case .qValue: (\.qValueStepHistory, \.qValueHistory)
        case .learningRate: (\.learningRateStepHistory, \.learningRateHistory)
        }
    }
}
