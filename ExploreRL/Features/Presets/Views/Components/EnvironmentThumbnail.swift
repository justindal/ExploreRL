import SwiftUI

struct EnvironmentThumbnail: View {
    let environmentID: String
    var size = 40.0

    var body: some View {
        EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: environmentID))
            .frame(width: size, height: size)
            .outlinedClip(in: .rect(cornerRadius: size / 4, style: .continuous))
            .accessibilityHidden(true)
    }
}
