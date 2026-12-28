import SwiftUI

struct ComparisonHeader: View {
    let environmentID: String
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: environmentID))
                .frame(width: 76, height: 76)
                .outlinedClip(in: .rect(cornerRadius: 19, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(environmentTitles[environmentID] ?? environmentID)
                    .font(.app(.title2).bold())
                    .foregroundStyle(AppColor.ink)
                Text("Two agents compared")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
