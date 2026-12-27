import SwiftUI
import UniformTypeIdentifiers

private struct PresetRequests: ViewModifier {
    @Binding var request: PresetRequest?
    let onImport: (EnvironmentPreset) -> Void
    @Environment(PresetsViewModel.self) private var presets
    @State private var name = ""
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: shows { $0.isEditing }) { editor }
            .alert(nameTitle, isPresented: shows { $0.asksForName }, presenting: request) {
                request in
                TextField("Preset name", text: $name)
                Button("Save") { commitName(for: request) }
                    .disabled(trimmedName.isEmpty)
                Button("Cancel", role: .cancel) {}
            } message: { request in
                if case .save(let settings, _) = request {
                    Text(
                        "Keeps the \(settings.config.algorithm.rawValue) and environment settings to start other runs with."
                    )
                }
            }
            .alert("Delete preset?", isPresented: shows { $0.isDeletion }, presenting: request) {
                request in
                Button("Delete", role: .destructive) {
                    if case .delete(let preset) = request { attempt { try presets.delete(preset) } }
                }
                Button("Cancel", role: .cancel) {}
            } message: { request in
                if case .delete(let preset) = request {
                    Text("“\(preset.name)” will be deleted. Agents trained with it are kept.")
                }
            }
            .fileImporter(
                isPresented: shows { $0.isImport },
                allowedContentTypes: [.environmentPreset, .json], onCompletion: importFile
            )
            .errorAlert($errorMessage)
            .onChange(of: suggestedName) {
                if let suggestedName { name = suggestedName }
            }
    }

    @ViewBuilder
    private var editor: some View {
        switch request {
        case .create(let environmentID): NewPresetSheet(environmentID: environmentID)
        case .edit(let preset): PresetEditorSheet(preset: preset, isNew: false)
        default: EmptyView()
        }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var nameTitle: String {
        if case .rename = request { "Rename preset" } else { "Save as preset" }
    }

    private var suggestedName: String? {
        switch request {
        case .rename(let preset): preset.name
        case .save(let settings, let name):
            presets.suggestedName(name, for: settings.environmentID)
        default: nil
        }
    }

    private func commitName(for request: PresetRequest) {
        switch request {
        case .rename(let preset):
            attempt { try presets.rename(preset, to: trimmedName) }
        case .save(let settings, _):
            attempt {
                try presets.save(EnvironmentPreset(name: trimmedName, settings: settings))
            }
        default: break
        }
    }

    private func importFile(_ result: Result<URL, any Error>) {
        Task {
            do {
                onImport(try await presets.importPreset(from: result.get()))
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func attempt(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func shows(_ matches: @escaping (PresetRequest) -> Bool) -> Binding<Bool> {
        Binding(
            get: { request.map(matches) ?? false },
            set: { if !$0, request.map(matches) == true { request = nil } })
    }
}

extension PresetRequest {
    fileprivate var isEditing: Bool {
        switch self {
        case .create, .edit: true
        default: false
        }
    }

    fileprivate var asksForName: Bool {
        switch self {
        case .rename, .save: true
        default: false
        }
    }

    fileprivate var isDeletion: Bool { if case .delete = self { true } else { false } }

    fileprivate var isImport: Bool { if case .importFile = self { true } else { false } }
}

extension View {
    func presetRequests(
        _ request: Binding<PresetRequest?>, onImport: @escaping (EnvironmentPreset) -> Void = { _ in }
    ) -> some View {
        modifier(PresetRequests(request: request, onImport: onImport))
    }

    func errorAlert(_ message: Binding<String?>) -> some View {
        alert(
            "Something went wrong",
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}
