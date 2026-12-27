import SwiftUI

struct RunPresetsSheet: View {
    let run: RunSettingsViewModel
    @State private var request: PresetRequest?
    @State private var inspectedID: UUID?
    @Environment(PresetsViewModel.self) private var presets

    var body: some View {
        SheetPage("Presets", detail: run.environmentTitle) {
            VStack(alignment: .leading, spacing: 24) { content }
                .navigationDestination(item: $inspectedID) { id in
                    PresetDetailView(
                        id: id, environmentID: run.environmentID, current: run.compared,
                        onUse: run.hasProgress || run.isLocked ? nil : { use($0) })
                }
        } actions: {
            if match == nil {
                Button("Save current settings", action: saveCurrent)
                    .buttonStyle(.capsuleAction)
            }
        }
        .presetRequests($request) { inspectedID = $0.id }
    }

    @ViewBuilder
    private var content: some View {
        if run.hasProgress {
            Label(
                "This run has already started. Reset it to start with a preset.",
                systemImage: "lock.fill"
            )
            .font(.app(.subheadline))
            .foregroundStyle(AppColor.secondaryInk)
            .padding(.horizontal, 8)
        }
        RunSettingsGroup(title: "Built in") {
            ForEach(EnvironmentPreset.builtIn(for: run.environmentID), content: row)
        }
        if !saved.isEmpty {
            RunSettingsGroup(title: "Yours") {
                ForEach(saved, content: row)
            }
        }
        SettingsRowGroup {
            SettingsRow(title: "New preset") {
                request = .create(environmentID: run.environmentID)
            }
            SettingsRow(title: "Import a preset") { request = .importFile }
        }
        .runSettingsCard()
    }

    private func row(_ preset: EnvironmentPreset) -> some View {
        HStack(spacing: 4) {
            ChoiceRow(
                title: preset.name, detail: preset.detailedSummary,
                isSelected: preset.id == match?.id
            ) { run.use(preset) }
            .disabled(!run.canUse(preset))
            Menu("More", systemImage: "ellipsis") {
                Button("Compare", systemImage: "arrow.left.arrow.right") {
                    inspectedID = preset.id
                }
                PresetMenuItems(preset: preset, request: $request)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .foregroundStyle(AppColor.secondaryInk)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
            .padding(.trailing, -12)
        }
    }

    private var saved: [EnvironmentPreset] { presets.presets(for: run.environmentID) }

    private var match: EnvironmentPreset? { presets.match(for: run.compared) }

    private func use(_ preset: EnvironmentPreset) {
        run.use(preset)
        inspectedID = nil
    }

    private func saveCurrent() {
        request = .save(
            run.compared,
            suggestedName: "\(run.environmentTitle) \(run.config.algorithm.rawValue)")
    }
}
