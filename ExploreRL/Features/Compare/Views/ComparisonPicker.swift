import SwiftUI

struct ComparisonPicker: View {
    let agent: SavedSession
    let candidates: ComparisonCandidates
    let onPick: (SavedSession) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        NavigationStack {
            Group {
                if candidates.isEmpty {
                    ContentUnavailableView(
                        "Nothing to Compare With", systemImage: "chart.xyaxis.line",
                        description: Text(
                            "This is your only agent for \(environmentTitle). Train another one there to compare them."
                        ))
                } else {
                    list
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.paper)
            .navigationTitle("Compare With")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #else
                .frame(minWidth: 420, idealWidth: 500, minHeight: 420)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var list: some View {
        List {
            section("Saved agents", candidates.saved) { SavedSessionRow(session: $0) }
            section(RecentRunList.title, candidates.recentRuns) { RecentRunRow(run: $0) }
        }
        .paperList()
    }

    @ViewBuilder
    private func section(
        _ title: String, _ agents: [SavedSession],
        @ViewBuilder row: @escaping (SavedSession) -> some View
    ) -> some View {
        if !agents.isEmpty {
            Section(title) {
                ForEach(agents) { other in
                    Button {
                        onPick(other)
                        dismiss()
                    } label: {
                        row(other)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(.plain)
                    .paperListRow()
                }
            }
        }
    }

    private var environmentTitle: String {
        environmentTitles[agent.environmentID] ?? agent.environmentID
    }
}
