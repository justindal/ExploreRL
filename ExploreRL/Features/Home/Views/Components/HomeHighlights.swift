import Gymnazo
import SwiftUI

struct HomeHighlights: View {
    let story: HomeStory
    let actions: HomeActions

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 24) {
                Group {
                    close
                    environments
                    suggestion
                }
                .frame(minWidth: 320, maxWidth: .infinity)
            }
            VStack(alignment: .leading, spacing: 32) {
                HStack(alignment: .top, spacing: 24) {
                    Group {
                        close
                        environments
                    }
                    .frame(minWidth: 320, maxWidth: .infinity)
                }
                suggestion
            }
            VStack(alignment: .leading, spacing: 32) {
                close
                environments
                suggestion
            }
        }
    }

    @ViewBuilder
    private var close: some View {
        if let run = story.unfinishedRun {
            section("Pick up where you left off") {
                HomeContinueCard(run: run) { actions.continueTraining(run, .recentRun) }
                    .homeRunSource(.recentRun, cornerRadius: 30)
            }
        } else if let agent = story.closeAgent {
            section("Almost there") {
                HomeCloseCard(agent: agent) { actions.continueTraining(agent.session, .closeAgent) }
                    .homeRunSource(.closeAgent, cornerRadius: 30)
            }
        }
    }

    @ViewBuilder
    private var environments: some View {
        if let collection = story.home.collection {
            section("Environments") {
                HomeCollectionCard(collection: collection) {
                    actions.openEnvironment($0, .environment($0))
                }
            }
        }
    }

    @ViewBuilder
    private var suggestion: some View {
        if let spec = story.suggestion {
            section("Try next") {
                HomeSuggestionCard(spec: spec) { actions.openEnvironment(spec.id, .suggestion) }
                    .homeRunSource(.suggestion, cornerRadius: 30)
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HomeSectionHeader(title: title)
            content()
        }
    }
}
