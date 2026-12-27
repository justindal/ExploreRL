import SwiftUI

struct PresetHeader<Actions: View>: View {
    let preset: EnvironmentPreset
    @ViewBuilder let actions: Actions
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        if usesPosters {
            PosterCard(poster: EnvironmentPoster(environmentID: preset.environmentID)) {
                Text(preset.name)
                    .font(.app(.largeTitle).bold())
                    .accessibilityAddTraits(.isHeader)
                Text(environmentTitle)
                    .opacity(0.8)
                Text(preset.summary)
                    .opacity(0.8)
            } content: {
                buttons
                    .padding(18)
            }
        } else {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    EnvironmentThumbnail(environmentID: preset.environmentID, size: 76)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(preset.name)
                            .font(.app(.title2).bold())
                            .foregroundStyle(AppColor.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text("\(environmentTitle), \(preset.summary)")
                            .font(.app(.subheadline))
                            .foregroundStyle(AppColor.secondaryInk)
                    }
                }
                buttons
            }
        }
    }

    private var buttons: some View { HStack(spacing: 10) { actions } }

    private var environmentTitle: String {
        environmentTitles[preset.environmentID] ?? preset.environmentID
    }
}
