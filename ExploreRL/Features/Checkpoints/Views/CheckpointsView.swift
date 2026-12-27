import SwiftUI

struct CheckpointsView: View {
    let source: CheckpointSource
    @State private var selectedStep: Int?
    @State private var confirmsContinue = false
    @State private var asksForName = false
    @State private var name = ""
    @State private var isWorking = false
    @State private var errorMessage: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let selected {
                        CheckpointSummary(checkpoint: selected, isBest: selected.step == best?.step)
                            .padding(.horizontal, 24)
                    }
                    CheckpointChart(
                        state: source.state, goal: source.goal, checkpoints: checkpoints,
                        selected: selected, onSelect: select)
                    CheckpointList(
                        checkpoints: checkpoints, selected: selected, best: best, onSelect: select
                    )
                    .padding(.horizontal, AppLayout.spacing)
                }
                .padding(.vertical, 12)
            }
            .background(AppColor.paper)
            .safeAreaInset(edge: .bottom, spacing: 0) { actions }
            .navigationTitle("Checkpoints")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                        .tint(.primary)
                }
            }
        }
        .interactiveDismissDisabled(isWorking)
        .presentationDragIndicator(.visible)
        #if os(macOS)
            .frame(width: 560, height: 680)
        #endif
        .confirmationDialog(
            "Go back to \(selected?.step.formatted() ?? "") steps?",
            isPresented: $confirmsContinue, titleVisibility: .visible
        ) {
            Button(source.continueTitle, action: continueTraining)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(source.continueMessage ?? "")
        }
        .alert("Save as Agent", isPresented: $asksForName) {
            TextField("Agent name", text: $name)
            Button("Save", action: save)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The agent as it was at \(selected?.step.formatted() ?? "") steps.")
        }
        .alert("Something Went Wrong", isPresented: showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button("Save as Agent", action: askForName)
                .buttonStyle(.quietCapsuleAction)
            Button(source.continueTitle) {
                if source.continueMessage == nil {
                    continueTraining()
                } else {
                    confirmsContinue = true
                }
            }
            .buttonStyle(.capsuleAction)
            .disabled(selected.map(source.canContinue) != true)
        }
        .disabled(isWorking || selected == nil)
        .environment(\.floatsCapsuleActions, true)
        .padding(AppLayout.spacing)
    }

    private var checkpoints: [RunCheckpoint] { source.checkpoints }

    private var best: RunCheckpoint? { checkpoints.count > 1 ? checkpoints.best : nil }

    private var selected: RunCheckpoint? {
        checkpoints.first { $0.step == selectedStep } ?? checkpoints.best ?? checkpoints.last
    }

    private func select(_ checkpoint: RunCheckpoint) {
        guard !isWorking else { return }
        selectedStep = checkpoint.step
    }

    private func askForName() {
        selectedStep = selected?.step
        let title = environmentTitles[source.environmentID] ?? source.environmentID
        name = SessionName.suggested(
            for: title, existing: SessionStorage.shared.listSessions().map(\.name))
        asksForName = true
    }

    private func save() {
        let title = environmentTitles[source.environmentID] ?? source.environmentID
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        perform { try await source.onSave($0, trimmed.isEmpty ? title : trimmed) }
    }

    private func continueTraining() {
        perform(source.onContinue)
    }

    private func perform(_ action: @escaping (RunCheckpoint) async throws -> Void) {
        guard let selected, !isWorking else { return }
        isWorking = true
        Task {
            defer { isWorking = false }
            do {
                try await action(selected)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private var showsError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }
}
