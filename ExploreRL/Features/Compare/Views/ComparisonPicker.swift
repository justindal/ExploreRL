import SwiftUI

struct ComparisonPicker: View {
    let agent: SavedSession
    let candidates: ComparisonCandidates
    let onPick: (SavedSession) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        SheetPage("Compare with", detail: candidates.isEmpty ? nil : detail) {
            if candidates.isEmpty {
                SheetEmptyState(
                    symbol: "chart.xyaxis.line", title: "Nothing to compare with",
                    message:
                        "This is your only agent for \(environmentTitle). Train another one there to compare them."
                )
            } else {
                AgentPickerList(saved: candidates.saved, recentRuns: candidates.recentRuns) {
                    onPick($0)
                    dismiss()
                }
            }
        }
    }

    private var detail: String { "Pick an agent to put beside \(name)." }

    private var name: String { agent.origin == .autosaved ? "this run" : agent.name }

    private var environmentTitle: String {
        environmentTitles[agent.environmentID] ?? agent.environmentID
    }
}
