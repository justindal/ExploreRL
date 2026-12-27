import SwiftUI

/// An environment's presets, as links to their pages.
struct PresetGroup<MenuItems: View>: View {
    let environmentID: String
    let presets: [EnvironmentPreset]
    @ViewBuilder let menu: (EnvironmentPreset) -> MenuItems
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        if usesPosters {
            PosterCard(poster: EnvironmentPoster(environmentID: environmentID)) {
                Text(title)
                    .font(.app(.title2).bold())
                    .accessibilityAddTraits(.isHeader)
                Text(presets.count == 1 ? "1 preset" : "\(presets.count.formatted()) presets")
                    .opacity(0.8)
            } content: {
                SettingsRowGroup { rows }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 4)
            }
        } else {
            RunSettingsGroup(title: title) { rows }
        }
    }

    private var rows: some View {
        ForEach(presets) { preset in
            NavigationLink(value: LibraryRoute.preset(preset.id)) { PresetRow(preset: preset) }
                .buttonStyle(.plain)
                .contextMenu { menu(preset) }
        }
    }

    private var title: String { environmentTitles[environmentID] ?? environmentID }
}

private struct PresetRow: View {
    let preset: EnvironmentPreset

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(preset.name)
                    .foregroundStyle(AppColor.ink)
                Text(preset.detailedSummary)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.app(.footnote).weight(.semibold))
                .foregroundStyle(AppColor.secondaryInk)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 12)
        .frame(minHeight: 52)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
