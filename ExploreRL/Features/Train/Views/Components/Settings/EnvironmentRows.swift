import SwiftUI

struct EnvironmentRows: View {
    @Bindable var viewModel: RunSettingsViewModel

    var body: some View {
        RunSettingsGroup(title: "Environment") {
            if viewModel.environmentDefinitions.contains(where: \.shapesObservations) {
                SettingsRow(
                    title: "Observations", value: viewModel.observationSummary,
                    isEmphasized: !viewModel.changedFields(in: .observations).isEmpty
                ) { viewModel.sheet = .observations }
            }
            ForEach(definitions) { definition in
                row(definition)
            }
            SettingsRow(
                title: "Seed", value: viewModel.seedSummary,
                isEmphasized: !viewModel.changedFields(in: .seeds).isEmpty
            ) { viewModel.sheet = .seeds }
        }
    }

    private var definitions: [SettingDefinition] {
        viewModel.environmentDefinitions.filter { $0.id != "seed" && !$0.shapesObservations }
    }

    @ViewBuilder
    private func row(_ definition: SettingDefinition) -> some View {
        let field = RunSettingField.environment(definition.id)
        if case .bool = definition.defaultValue {
            SettingFlagRow(
                title: definition.label, detail: definition.description,
                isOn: $viewModel[flag: field]
            )
            .disabled(viewModel.isLocked)
        } else {
            SettingsRow(
                title: definition.label, value: viewModel.valueText(for: field),
                isEmphasized: viewModel.isChanged(field)
            ) { viewModel.sheet = .environment(definition.id) }
        }
    }
}
