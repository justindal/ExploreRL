import SwiftUI

struct SessionHero: View {
    let session: SavedSession

    var body: some View {
        EnvironmentPosterArt(poster: poster)
            .frame(minHeight: 236)
            .overlay(alignment: .topLeading) {
                SessionTitle(session: session, color: poster.ink)
                    .padding(20)
            }
            .outlinedClip(in: .rect(cornerRadius: 30, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: session.environmentID) }
}
