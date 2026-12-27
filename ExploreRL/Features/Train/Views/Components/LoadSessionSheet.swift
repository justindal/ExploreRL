import SwiftUI

struct LoadSessionSheet: View {
    let environmentID: String
    let onLoad: (SavedSession) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.environmentTitles) private var environmentTitles
    @State private var viewModel = LibraryViewModel()

    var body: some View {
        SheetPage("Load agent", detail: isEmpty ? nil : "Keep training one of your \(title) agents.") {
            if isEmpty {
                SheetEmptyState(
                    symbol: "archivebox.fill", title: "No \(title) agents yet",
                    message: "Train one here and save it, and you can load it again later.")
            } else {
                AgentPickerList(
                    saved: saved, recentRuns: recentRuns,
                    issue: { SessionCompatibility.issue(with: $0)?.message }
                ) {
                    onLoad($0)
                    dismiss()
                }
            }
        }
        .onAppear(perform: viewModel.loadSessions)
    }

    private var saved: [SavedSession] {
        viewModel.sessions.filter { $0.environmentID == environmentID }
    }

    private var recentRuns: [SavedSession] {
        viewModel.recentRuns.filter { $0.environmentID == environmentID }
    }

    private var isEmpty: Bool { saved.isEmpty && recentRuns.isEmpty }

    private var title: String { environmentTitles[environmentID] ?? environmentID }
}
