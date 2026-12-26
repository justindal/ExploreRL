//
//  SaveSessionSheet.swift
//  ExploreRL
//

import SwiftUI

struct SaveSessionSheet: View {
    let environmentTitle: String
    let algorithmType: AlgorithmType
    let existingNames: () -> [String]
    let updatableAgent: () -> SavedSession?
    let onSave: (String) async throws -> Void
    let onUpdate: (SavedSession) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var errorMessage: String?
    @State private var parent: SavedSession?
    @State private var updatesParent = false
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if let parent {
                    Section {
                        Picker("Save as", selection: $updatesParent) {
                            Text("Keep as New").tag(false)
                            Text("Update \(parent.name)").tag(true)
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    } footer: {
                        if updatesParent {
                            Text("This run replaces what \(parent.name) has learned so far.")
                        }
                    }
                }

                if !updatesParent {
                    Section {
                        TextField("Session Name", text: $name)
                            .textFieldStyle(.plain)
                    }
                }

                Section {
                    LabeledContent("Environment", value: environmentTitle)
                    LabeledContent("Algorithm", value: algorithmType.rawValue)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.app(.caption))
                    }
                }
            }
            .navigationTitle("Save Session")
            #if os(macOS)
                .formStyle(.grouped)
                .frame(minWidth: 380, idealWidth: 440, minHeight: 260)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(updatesParent ? "Update" : "Save") { save() }
                        .disabled(!canSave)
                }
            }
            .onAppear {
                parent = updatableAgent()
                name = SessionName.suggested(for: environmentTitle, existing: existingNames())
            }
        }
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
