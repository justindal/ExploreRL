import SwiftUI

struct PresetEditorSheet: View {
    let preset: EnvironmentPreset
    let isNew: Bool
    @State private var name: String
    @State private var viewModel: RunSettingsViewModel
    @State private var errorMessage: String?
    @Environment(PresetsViewModel.self) private var presets
    @Environment(\.environmentTitles) private var environmentTitles
    @Environment(\.dismiss) private var dismiss

    init(preset: EnvironmentPreset, isNew: Bool) {
        self.preset = preset
        self.isNew = isNew
        _name = State(initialValue: preset.name)
        _viewModel = State(initialValue: RunSettingsViewModel(draft: preset))
    }

    var body: some View {
        SheetPage(
            isNew ? "New preset" : "Edit preset",
            detail: environmentTitles[preset.environmentID] ?? preset.environmentID
        ) {
            SheetTextField(title: "Preset name", text: $name)
            VStack(alignment: .leading, spacing: 14) {
                TrainingLengthSection(viewModel: viewModel)
                EarlyStoppingRow(viewModel: viewModel)
            }
            EnvironmentRows(viewModel: viewModel)
            AlgorithmPicker(
                algorithms: viewModel.availableAlgorithms,
                selection: viewModel.config.algorithm, onSelect: viewModel.selectAlgorithm)
            LearningRows(viewModel: viewModel)
            if let errorMessage { SheetError(message: errorMessage) }
        } actions: {
            Button("Save", action: save)
                .buttonStyle(.capsuleAction)
                .disabled(edited.name.isEmpty || viewModel.hasInvalidText)
        }
        .sheet(item: $viewModel.sheet) { sheet in
            RunSettingSheetView(sheet: sheet, viewModel: viewModel)
        }
        .interactiveDismissDisabled(edited != preset)
        .task { await viewModel.loadDraft() }
    }

    private var edited: EnvironmentPreset {
        EnvironmentPreset(
            id: preset.id, name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            environmentID: preset.environmentID, config: viewModel.config,
            settings: viewModel.settings, modifiedAt: preset.modifiedAt)
    }

    private func save() {
        do {
            try presets.save(edited)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
