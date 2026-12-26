struct ComparisonValue: Equatable {
    let text: String
    var isMissing = false

    static func missing(_ text: String) -> ComparisonValue {
        ComparisonValue(text: text, isMissing: true)
    }
}

struct ComparisonRow: Identifiable, Equatable {
    let title: String
    let values: AgentPair<ComparisonValue>

    var id: String { title }
}

struct ComparisonGroup: Identifiable, Equatable {
    let title: String
    let rows: [ComparisonRow]

    var id: String { title }

    /// Whether the rows need the group's title to make sense.
    var needsTitle: Bool { rows.map(\.title) != [title] }
}
