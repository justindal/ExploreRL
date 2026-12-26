import Gymnazo
import SwiftUI

struct WorkspaceHeroBar: View {
    let story: HomeStory
    let actions: HomeActions

    var body: some View {
        if story.runID != nil {
            EmptyView()
        } else if let session = story.latest {
            HomeHeroBar(
                title: "Watch it play",
                detail:
                    "Trained \(session.savedAt.formatted(.relative(presentation: .named))) with \(session.algorithmType.rawValue)",
                action: { actions.evaluate(session) }
            ) {
                HomeHeroPlayButton(title: "Watch") { actions.evaluate(session) }
            }
        } else if let spec = story.firstSpec {
            HomeHeroBar(
                title: "Start with \(spec.title)", detail: spec.description ?? "",
                action: { actions.openEnvironment(spec.id, .hero) }
            ) {
                HomeHeroPlayButton(title: "Start") { actions.openEnvironment(spec.id, .hero) }
            }
        }
    }
}
