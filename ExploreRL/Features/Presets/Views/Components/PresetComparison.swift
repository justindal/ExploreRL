import SwiftUI

struct PresetComparison: View {
    let preset: EnvironmentPreset
    let options: [PresetBaseline]
    @Binding var selection: String?

    var body: some View {
        if let baseline = options.first(where: { $0.id == selection }) ?? options.first {
            VStack(alignment: .leading, spacing: 16) {
                picker(baseline)
                details(baseline)
            }
            .surfacePanel()
        }
    }

    @ViewBuilder
    private func picker(_ baseline: PresetBaseline) -> some View {
        if options.count > 1 {
            Menu {
                Picker("Compared with", selection: Binding(
                    get: { baseline.id }, set: { selection = $0 })
                ) {
                    ForEach(options) { Text($0.name).tag($0.id) }
                }
                .pickerStyle(.inline)
            } label: {
                title(baseline)
            }
            .buttonStyle(.plain)
        } else {
            title(baseline)
        }
    }

    private func title(_ baseline: PresetBaseline) -> some View {
        HStack(spacing: 6) {
            Text("Compared with")
                .foregroundStyle(AppColor.ink)
            Text(baseline.name)
                .foregroundStyle(options.count > 1 ? AppColor.brand : AppColor.ink)
                .multilineTextAlignment(.leading)
            if options.count > 1 {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.app(.footnote).weight(.semibold))
                    .foregroundStyle(AppColor.brand)
                    .accessibilityHidden(true)
            }
        }
        .font(.app(.headline))
        .frame(minHeight: options.count > 1 ? 44 : nil)
        .contentShape(.rect)
    }

    @ViewBuilder
    private func details(_ baseline: PresetBaseline) -> some View {
        let comparison = SettingsComparison(
            AgentPair(baseline.settings, ComparedSettings(preset)))
        if comparison.isIdentical {
            Text("Both have the same settings.")
                .font(.app(.subheadline))
                .foregroundStyle(AppColor.secondaryInk)
        }
        if !comparison.groups.isEmpty {
            ComparisonTable(
                title: "Settings", detail: "Only what differs", groups: comparison.groups,
                names: AgentPair(baseline.name, preset.name), showsLineKeys: false)
        }
        if let topics = comparison.ownTopics?.first {
            OwnSettingsList(title: "Settings of \(baseline.name)", topics: topics)
        }
    }
}
