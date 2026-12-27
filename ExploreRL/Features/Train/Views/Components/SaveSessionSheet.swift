import SwiftUI

struct SaveSessionSheet: View {
    let environmentID: String
    let runName: String
    let summary: String
    let existingNames: () -> [String]
    let updatableAgent: () -> SavedSession?
    let onSave: (String) async throws -> Void
    let onUpdate: (SavedSession) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var errorMessage: String?
    @State private var parent: SavedSession?
    @State private var updatesParent = false
    @State private var isSaving = false

    var body: some View {
        FittedSheet("Save agent", detail: "It goes to your Library with everything it has learned.") {
            SaveSessionForm(
                poster: EnvironmentPoster(environmentID: environmentID), summary: summary,
                parentName: parent?.name, name: $name, updatesParent: $updatesParent)
            if let errorMessage {
                SheetError(message: errorMessage)
            }
            Button(buttonTitle, action: save)
                .buttonStyle(.capsuleAction)
                .disabled(!canSave)
        }
        .interactiveDismissDisabled(isSaving)
        .animation(.snappy(duration: 0.25), value: updatesParent)
        .onAppear {
            parent = updatableAgent()
            name = SessionName.suggested(for: runName, existing: existingNames())
        }
    }

    private var buttonTitle: String {
        if isSaving { return "Saving…" }
        return updatesParent ? "Update agent" : "Save agent"
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSave: Bool { !isSaving && (updatesParent || !trimmedName.isEmpty) }

    private func save() {
        guard canSave else { return }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                if updatesParent, let parent {
                    try await onUpdate(parent)
                } else {
                    try await onSave(trimmedName)
                }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
