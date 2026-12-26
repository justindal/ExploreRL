import SwiftUI

struct StagePosterPicture: View {
    let poster: EnvironmentPoster

    var body: some View {
        EnvironmentPosterArt(poster: poster, fillsSky: true)
            .aspectRatio(1.5, contentMode: .fit)
            .stageSky(poster == .frozenLake ? poster.sky : poster.background)
    }
}
