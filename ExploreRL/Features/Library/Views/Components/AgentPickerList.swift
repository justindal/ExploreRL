import SwiftUI

/// Saved agents and recent runs to pick one from.
struct AgentPickerList: View {
    let saved: [SavedSession]
    let recentRuns: [SavedSession]
    var issue: (SavedSession) -> String? = { _ in nil }
    let onPick: (SavedSession) -> Void

    var body: some View {
        group("Saved agents", saved) { SavedSessionRow(session: $0) }
        group(RecentRunList.title, recentRuns) { RecentRunRow(run: $0) }
    }

    @ViewBuilder
    private func group(
        _ title: String, _ agents: [SavedSession],
        @ViewBuilder row: @escaping (SavedSession) -> some View
    ) -> some View {
        if !agents.isEmpty {
            RunSettingsGroup(title: title) {
                ForEach(agents) { agent in
                    if let issue = issue(agent) {
                        VStack(alignment: .leading, spacing: 4) {
                            row(agent)
                                .opacity(0.4)
                            SessionNotice(message: issue)
                                .padding(.bottom, 6)
                        }
                        .padding(.vertical, 6)
                        .accessibilityElement(children: .combine)
                    } else {
                        Button { onPick(agent) } label: {
                            row(agent)
                                .padding(.vertical, 6)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
