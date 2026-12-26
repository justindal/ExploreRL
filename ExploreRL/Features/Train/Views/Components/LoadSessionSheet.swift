import SwiftUI

struct LoadSessionSheet: View {
    let environmentID: String
    let onLoad: (SavedSession) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = LibraryViewModel()

    private var filteredSessions: [SavedSession] {
        viewModel.sessions.filter { $0.environmentID == environmentID }
    }

    private var recentRuns: [SavedSession] {
        viewModel.recentRuns.filter { $0.environmentID == environmentID }
    }

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.sessions.isEmpty && viewModel.recentRuns.isEmpty {
                    ContentUnavailableView(
                        "No Saved Sessions",
                        systemImage: "tray",
                        description: Text("Save a training session first.")
                    )
                } else if filteredSessions.isEmpty && recentRuns.isEmpty {
                    ContentUnavailableView(
                        "No Sessions for \(environmentID)",
                        systemImage: "tray",
                        description: Text(
                            "Save a training session for this environment first."
                        )
                    )
                } else {
                    List {
                        rows(filteredSessions) { SavedSessionRow(session: $0) }
                        if !recentRuns.isEmpty {
                            Section("Recent runs") {
                                rows(recentRuns) { RecentRunRow(run: $0) }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Load Session")
            #if os(macOS)
                .frame(minWidth: 400, idealWidth: 500, minHeight: 400)
            #endif
            .onAppear {
                viewModel.loadSessions()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func rows(
        _ sessions: [SavedSession], @ViewBuilder row: @escaping (SavedSession) -> some View
    ) -> some View {
        ForEach(sessions) { session in
            let issue = SessionCompatibility.issue(with: session)
            Button {
                onLoad(session)
                dismiss()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    row(session)
                    if let issue {
                        SessionNotice(message: issue.message)
                    }
                }
            }
            .tint(.primary)
            .disabled(issue != nil)
            #if os(macOS)
                .listRowSeparator(.hidden)
            #endif
        }
    }
}
