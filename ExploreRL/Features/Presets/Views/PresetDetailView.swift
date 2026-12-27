import SwiftUI

struct PresetDetailView: View {
    let id: UUID
    let environmentID: String?
    var current: ComparedSettings?
    let onUse: ((EnvironmentPreset) -> Void)?
    @State private var request: PresetRequest?
    @State private var baselineID: String?
    @Environment(PresetsViewModel.self) private var presets
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            if let preset {
                VStack(alignment: .leading, spacing: 24) {
                    PresetHeader(preset: preset) { actions(for: preset) }
                    PresetComparison(
                        preset: preset, options: baselines(for: preset), selection: $baselineID)
                    OwnSettingsList(title: "All settings", topics: preset.topics)
                        .surfacePanel()
                }
                .padding(AppLayout.spacing)
                .frame(maxWidth: 640)
                .frame(minWidth: 0, maxWidth: .infinity)
            }
        }
        .labeledContentStyle(AdaptiveLabeledContentStyle())
        .background(AppColor.paper)
        .navigationTitle("Preset")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if let preset {
                ToolbarItem(placement: .primaryAction) {
                    Menu("More", systemImage: "ellipsis") {
                        PresetMenuItems(preset: preset, request: $request)
                    }
                    .menuIndicator(.hidden)
                    .tint(.primary)
                }
            }
        }
        .presetRequests($request)
        .onChange(of: preset == nil) { _, isGone in
            if isGone { dismiss() }
        }
    }

    @ViewBuilder
    private func actions(for preset: EnvironmentPreset) -> some View {
        if !preset.isBuiltIn {
            Button("Edit") { request = .edit(preset) }
                .buttonStyle(.quietCapsuleAction)
        }
        if let onUse {
            Button("Use preset") { onUse(preset) }
                .buttonStyle(.capsuleAction)
        }
    }

    private var preset: EnvironmentPreset? {
        if let environmentID {
            presets.choices(for: environmentID).first { $0.id == id }
        } else {
            presets.preset(withID: id)
        }
    }

    private func baselines(for preset: EnvironmentPreset) -> [PresetBaseline] {
        PresetBaseline.options(
            for: preset, among: presets.choices(for: preset.environmentID), current: current)
    }
}
