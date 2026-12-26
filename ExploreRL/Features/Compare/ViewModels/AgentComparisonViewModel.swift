import Foundation

@Observable
final class AgentComparisonViewModel {
    let agents: AgentPair<SavedSession>
    let names: AgentPair<String>
    @ObservationIgnored private(set) lazy var results = ResultComparison(agents)
    @ObservationIgnored private(set) lazy var settings = SettingsComparison(agents)
    private(set) var curves: AgentPair<ComparisonCurve>?
    @ObservationIgnored private var loading: Task<Void, Never>?
    private let storage: SessionStorage

    init(_ agents: AgentPair<SavedSession>, storage: SessionStorage = .shared) {
        self.agents = agents
        self.storage = storage
        names = agents.names
    }

    func load() async {
        if loading == nil {
            loading = Task {
                async let first = storage.comparisonCurve(for: agents.first)
                async let second = storage.comparisonCurve(for: agents.second)
                curves = await AgentPair(first, second)
            }
        }
        await loading?.value
    }

    var environmentID: String { agents.first.environmentID }

    /// What the reader should know before trusting the comparison.
    var notices: [String] {
        var notices: [String] = []
        let versions = agents.map(EnvironmentVersion.recorded)
        if let first = versions.first, let second = versions.second, first != second {
            notices.append(
                "These agents trained on different versions of this environment, so their rewards may not mean the same."
            )
        }
        for slot in AgentSlot.allCases {
            guard let curve = curves?[slot] else { continue }
            if curve.isDamaged {
                notices.append(
                    curve.points.isEmpty
                        ? "The charts of \(names[slot]) are damaged, so it has no line."
                        : "The charts of \(names[slot]) are damaged. Its line comes from a short copy."
                )
            } else if curve.points.isEmpty {
                notices.append("\(names[slot]) hasn't finished an episode, so it has no line.")
            }
        }
        return notices
    }
}
