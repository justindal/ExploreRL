import Gymnazo
import SwiftUI

struct NewPresetSheet: View {
    @State private var environmentID: String?
    @State private var specs: [EnvSpec] = []
    @Environment(PresetsViewModel.self) private var presets

    init(environmentID: String?) {
        _environmentID = State(initialValue: environmentID)
    }

    var body: some View {
        if let environmentID {
            PresetEditorSheet(preset: newPreset(for: environmentID), isNew: true)
        } else {
            SheetPage("New preset", detail: "Choose its environment.") {
                ForEach(categories, id: \.self) { category in
                    RunSettingsGroup(title: category.rawValue) {
                        ForEach(specs.filter { $0.category ?? .other == category }, id: \.id) {
                            spec in
                            row(spec)
                        }
                    }
                }
            }
            .task {
                specs = await Gymnazo.registry().values.sorted { $0.title < $1.title }
                    .withoutVersionAliases
            }
        }
    }

    private var categories: [EnvCategory] {
        EnvCategory.allCases.filter { category in
            specs.contains { $0.category ?? .other == category }
        }
    }

    private func row(_ spec: EnvSpec) -> some View {
        Button { environmentID = spec.id } label: {
            HStack(spacing: 12) {
                EnvironmentThumbnail(environmentID: spec.id)
                SettingsRowLabel(title: spec.title)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(AppColor.ink)
    }

    private func newPreset(for environmentID: String) -> EnvironmentPreset {
        let defaults = EnvironmentPreset.defaults(for: environmentID)
        return EnvironmentPreset(
            name: presets.suggestedName("My preset", for: environmentID),
            environmentID: environmentID, config: defaults.config, settings: defaults.settings)
    }
}
