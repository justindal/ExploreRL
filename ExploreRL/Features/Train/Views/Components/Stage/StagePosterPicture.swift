import SwiftUI

struct StagePosterPicture: View {
    let poster: EnvironmentPoster

    var body: some View {
        EnvironmentPosterArt(poster: poster)
            .aspectRatio(1.5, contentMode: .fit)
            .stageSky(poster.background)
    }
}
