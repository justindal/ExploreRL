import SwiftUI

enum RecentRunRequest {
    case keep(SavedSession)
    case update(SavedSession, from: SavedSession)
}

extension View {
    func recentRunPrompts(
        _ request: Binding<RecentRunRequest?>, viewModel: LibraryViewModel,
        onUpdate: @escaping (_ agent: SavedSession, _ run: SavedSession) -> Void
    ) -> some View {
        modifier(RecentRunPrompts(request: request, viewModel: viewModel, onUpdate: onUpdate))
    }
}

private struct RecentRunPrompts: ViewModifier {
    @Binding var request: RecentRunRequest?
    @Bindable var viewModel: LibraryViewModel
    let onUpdate: (SavedSession, SavedSession) -> Void
    @State private var name = ""
    @Environment(\.environmentTitles) private var environmentTitles

    func body(content: Content) -> some View {
        content
            .onChange(of: runToKeep?.id) {
                guard let run = runToKeep else { return }
                name = SessionName.suggested(
                    for: environmentTitles[run.environmentID] ?? run.environmentID,
                    existing: viewModel.sessions.map(\.name))
            }
            .alert("Keep Run", isPresented: isPresented(runToKeep != nil), presenting: runToKeep) {
                run in
                TextField("Session name", text: $name)
                Button("Keep") { viewModel.keep(run, as: name) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("It moves to your saved agents.")
            }
            .alert(
                "Update \(agentToUpdate?.agent.name ?? "")?",
                isPresented: isPresented(agentToUpdate != nil), presenting: agentToUpdate
            ) { update in
                Button("Update", role: .destructive) {
                    if viewModel.update(update.agent, from: update.run) {
                        onUpdate(update.agent, update.run)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { update in
                Text("This run replaces what \(update.agent.name) has learned so far.")
            }
            .alert(
                "Couldn't Save",
                isPresented: Binding(
                    get: { viewModel.recentRunError != nil },
                    set: { if !$0 { viewModel.recentRunError = nil } })
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.recentRunError ?? "")
            }
    }

    private var runToKeep: SavedSession? {
        if case .keep(let run) = request { run } else { nil }
    }

    private var agentToUpdate: (agent: SavedSession, run: SavedSession)? {
        if case .update(let agent, let run) = request { (agent, run) } else { nil }
    }

    private func isPresented(_ isShown: Bool) -> Binding<Bool> {
        Binding(get: { isShown }, set: { if !$0 { request = nil } })
    }
}
