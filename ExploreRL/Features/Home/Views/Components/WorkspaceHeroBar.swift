import Gymnazo
import SwiftUI

struct WorkspaceHeroBar: View {
    let story: HomeStory
    let actions: HomeActions

    var body: some View {
        if let runID = story.runID {
            if story.vm.isFinished(runID) {
                HomeFinishedBar(vm: story.vm) { actions.openEnvironment(runID, .hero) }
            }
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
