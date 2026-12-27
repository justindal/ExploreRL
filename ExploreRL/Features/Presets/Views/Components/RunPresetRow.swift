import SwiftUI

struct RunPresetRow: View {
    let viewModel: RunSettingsViewModel
    @Environment(PresetsViewModel.self) private var presets

    var body: some View {
        SettingsRow(
            title: "Preset", value: presets.match(for: viewModel.compared)?.name ?? "Custom"
        ) { viewModel.showsPresets = true }
        .runSettingsCard()
    }
}
