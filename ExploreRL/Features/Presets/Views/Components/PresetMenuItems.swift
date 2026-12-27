import CoreTransferable
import SwiftUI

struct PresetMenuItems: View {
    let preset: EnvironmentPreset
    @Binding var request: PresetRequest?
    @Environment(PresetsViewModel.self) private var presets

    var body: some View {
        if !preset.isBuiltIn {
            Button("Edit", systemImage: "slider.horizontal.3") { request = .edit(preset) }
            Button("Rename", systemImage: "pencil") { request = .rename(preset) }
        }
        Button("Duplicate", systemImage: "plus.square.on.square") {
            request = .save(ComparedSettings(preset), suggestedName: preset.name)
        }
        if !preset.isBuiltIn {
            ShareLink(item: preset, preview: SharePreview(preset.name)) {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive) {
                request = .delete(preset)
            }
        }
    }
}

struct SavePresetButton: View {
    let session: SavedSession
    var title = "Save Settings as Preset"
    @Environment(\.savePreset) private var savePreset

    var body: some View {
        Button(title, systemImage: "slider.horizontal.3") { savePreset(session) }
    }
}
