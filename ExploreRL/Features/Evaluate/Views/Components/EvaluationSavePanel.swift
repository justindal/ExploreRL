import SwiftUI

struct EvaluationSavePanel: View {
    let saving: EvaluationSaving
    @State private var asksForName = false
    @State private var name = ""
    @State private var errorMessage: String?

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: saving.savedName == nil ? "archivebox.fill" : "checkmark")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .background(tint.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(saving.savedName == nil ? "Save this agent" : "Saved to your Library")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(saving.savedName ?? "Keep a copy in your Library.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if saving.savedName == nil {
                PlayCapsuleButton(title: "Save") {
                    name = saving.suggestedName()
                    asksForName = true
                }
                .accessibilityLabel("Save this agent")
            }
        }
        .surfacePanel(padding: 14)
        .animation(.smooth(duration: 0.3), value: saving.savedName)
        .alert("Save this agent", isPresented: $asksForName) {
            TextField("Agent name", text: $name)
            Button("Save", action: save)
            Button("Cancel", role: .cancel) {}
        }
        .alert("The agent couldn't be saved", isPresented: showsError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var tint: Color { saving.savedName == nil ? AppColor.brand : AppColor.improving }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try saving.save(trimmed.isEmpty ? saving.suggestedName() : trimmed)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var showsError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }
}
