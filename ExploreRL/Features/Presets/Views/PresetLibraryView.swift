import SwiftUI

struct PresetLibraryView: View {
    @State private var request: PresetRequest?
    @Environment(PresetsViewModel.self) private var presets
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if presets.presets.isEmpty {
                    empty
                } else {
                    ForEach(environments, id: \.self) { id in
                        PresetGroup(environmentID: id, presets: presets.presets(for: id)) {
                            PresetMenuItems(preset: $0, request: $request)
                        }
                    }
                }
            }
            .padding(AppLayout.spacing)
            .frame(maxWidth: 640)
            .frame(minWidth: 0, maxWidth: .infinity)
        }
        .background(AppColor.paper)
        .navigationTitle("Presets")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Add", systemImage: "plus") {
                    Button("New Preset", systemImage: "slider.horizontal.3", action: create)
                    Button("Import", systemImage: "square.and.arrow.down") {
                        request = .importFile
                    }
                }
                .menuIndicator(.hidden)
            }
        }
        .presetRequests($request) { presets.presetToShow = $0.id }
    }

    private var empty: some View {
        VStack(spacing: 0) {
            SheetEmptyState(
                symbol: "slider.horizontal.3", title: "No presets yet",
                message:
                    "Presets keep the settings of an environment, so you can start other runs with them or share them."
            )
            HStack(spacing: 10) {
                Button("Import") { request = .importFile }
                    .buttonStyle(.quietCapsuleAction)
                Button("New preset", action: create)
                    .buttonStyle(.capsuleAction)
            }
        }
    }

    private var environments: [String] {
        Set(presets.presets.map(\.environmentID)).sorted {
            (environmentTitles[$0] ?? $0) < (environmentTitles[$1] ?? $1)
        }
    }

    private func create() { request = .create(environmentID: nil) }
}
