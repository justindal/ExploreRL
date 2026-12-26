nonisolated enum AgentSlot: CaseIterable, Hashable, Sendable {
    case first
    case second
}

nonisolated struct AgentPair<Value> {
    var first: Value
    var second: Value

    init(_ first: Value, _ second: Value) {
        self.first = first
        self.second = second
    }

    subscript(slot: AgentSlot) -> Value {
        switch slot {
        case .first: first
        case .second: second
        }
    }

    func map<Result>(_ transform: (Value) throws -> Result) rethrows -> AgentPair<Result> {
        try AgentPair<Result>(transform(first), transform(second))
    }
}

nonisolated extension AgentPair: Equatable where Value: Equatable {
    var isSame: Bool { first == second }
}

nonisolated extension AgentPair: Sendable where Value: Sendable {}

extension AgentPair<SavedSession> {
    /// The agents' names, with a detail added when both have the same one.
    var names: AgentPair<String> {
        let names = map(\.name)
        guard names.isSame else { return names }
        let details = [
            map(\.algorithmType.rawValue), map(\.stepsText), map { $0.savedDescription() },
        ]
        let detail = details.first { !$0.isSame } ?? AgentPair<String>("1", "2")
        return AgentPair<String>(
            "\(names.first) (\(detail.first))", "\(names.second) (\(detail.second))")
    }
}
