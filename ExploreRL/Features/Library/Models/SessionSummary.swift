import Foundation

struct SessionFact: Identifiable, Equatable {
    let title: String
    let value: String

    var id: String { title }

    init(_ title: String, _ value: String) {
        self.title = title
        self.value = value
    }

    init<Value: BinaryFloatingPoint>(_ title: String, _ value: Value) {
        self.init(title, Double(value).formatted(.number.precision(.significantDigits(1...4))))
    }

    static func title(forKey key: String) -> String {
        key.split(separator: "_")
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
    }
}

extension SavedSession {
    func savedDescription(calendar: Calendar = .current) -> String {
        let savedAt = origin == .autosaved ? modifiedAt : savedAt
        let time = savedAt.formatted(date: .omitted, time: .shortened)
        if calendar.isDateInToday(savedAt) { return "saved today at \(time)" }
        if calendar.isDateInYesterday(savedAt) { return "saved yesterday at \(time)" }
        return "saved \(savedAt.formatted(date: .abbreviated, time: .omitted))"
    }

    func trainedDescription(environmentTitle: String) -> String {
        let steps = "rained for \(results.currentTimestep.formatted()) steps"
        return name.localizedStandardContains(environmentTitle)
            ? "T\(steps)" : "\(environmentTitle), t\(steps)"
    }

    func goalDescription(_ goal: Double?) -> String? {
        guard let goal, let reward = results.meanReward else { return nil }
        let remaining = goal - reward
        if remaining > 0 { return "\(remaining.rewardText) points to solved" }
        return results.isSolved(goal: goal) ? "Solved" : nil
    }

    var progressFacts: [SessionFact] {
        let state = results
        var facts = [
            SessionFact("Best reward", state.bestReward?.rewardText ?? "—"),
            SessionFact(
                "Trained",
                "\(state.currentTimestep.formatted()) of \(trainingConfig.totalTimesteps.formatted()) steps"),
            SessionFact("Episodes", state.episodeCount.formatted()),
        ]
        if let stop = state.currentEarlyStop {
            facts.append(SessionFact("Stopped early", stop.title))
        }
        if let length = state.meanEpisodeLength {
            facts.append(
                SessionFact("Episode length", length.formatted(.number.precision(.fractionLength(0)))))
        }
        if let rate = state.explorationRate, rate.isFinite {
            facts.append(
                SessionFact("Exploring", rate.formatted(.percent.precision(.fractionLength(0...1)))))
        }
        return facts
    }

    var keySettings: [SessionFact] {
        hyperparameters.filter { ["Learning rate", "Batch size"].contains($0.title) }
    }

    var hyperparameters: [SessionFact] {
        let config = trainingConfig
        let seed = SessionFact("Seed", config.seed.isEmpty ? "None" : config.seed)
        switch algorithmType {
        case .qLearning, .sarsa:
            let values = config.tabular
            return [
                seed,
                SessionFact("Learning rate", values.learningRate),
                SessionFact("Gamma", values.gamma),
                SessionFact("Epsilon", values.epsilon),
                SessionFact("Epsilon decay", values.epsilonDecay),
                SessionFact("Minimum epsilon", values.minEpsilon),
            ]
        case .dqn:
            let values = config.dqn
            return [
                seed,
                SessionFact("Learning rate", values.learningRate),
                SessionFact("Gamma", values.gamma),
                SessionFact("Buffer size", values.bufferSize.formatted()),
                SessionFact("Batch size", values.batchSize.formatted()),
                SessionFact("Tau", values.tau),
                SessionFact("Exploration", values.explorationFraction),
                values.upgradeNames.isEmpty
                    ? nil
                    : SessionFact("Upgrades", values.upgradeNames.joined(separator: ", ")),
            ].compactMap(\.self)
        case .ppo:
            let values = config.ppo
            return [
                seed,
                SessionFact("Learning rate", values.learningRate),
                SessionFact("Gamma", values.gamma),
                SessionFact("Rollout steps", values.nSteps.formatted()),
                SessionFact("Batch size", values.batchSize.formatted()),
                SessionFact("Epochs", values.nEpochs.formatted()),
                SessionFact("Clip range", values.clipRange),
            ]
        case .sac:
            let values = config.sac
            return [
                seed,
                SessionFact("Learning rate", values.learningRate),
                SessionFact("Gamma", values.gamma),
                SessionFact("Buffer size", values.bufferSize.formatted()),
                SessionFact("Batch size", values.batchSize.formatted()),
                SessionFact("Tau", values.tau),
            ]
        case .td3:
            let values = config.td3
            return [
                seed,
                SessionFact("Learning rate", values.learningRate),
                SessionFact("Gamma", values.gamma),
                SessionFact("Buffer size", values.bufferSize.formatted()),
                SessionFact("Batch size", values.batchSize.formatted()),
                SessionFact("Tau", values.tau),
            ]
        }
    }

    var environmentFacts: [SessionFact] {
        envSettings
            .filter { key, value in
                if key.hasPrefix("_") { return false }
                if case .string(let text) = value { return !text.isEmpty }
                return true
            }
            .sorted { $0.key < $1.key }
            .map { key, value in
                SessionFact(SessionFact.title(forKey: key), value.displayString)
            }
    }
}
