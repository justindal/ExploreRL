import Foundation
import Gymnazo

@MainActor
struct HomeStory {
    let specs: [EnvSpec]
    let runID: String?
    let home: HomeViewModel
    let vm: TrainViewModel

    var headline: HomeHeadline {
        if let runID {
            .run(
                named: title(for: runID), state: vm.trainingState(for: runID),
                goal: spec(for: runID)?.rewardThreshold, isCompiling: vm.isCompiling(runID))
        } else if let latest {
            .agent(
                named: spec(for: latest.environmentID)?.title ?? latest.environmentID,
                session: latest, goal: spec(for: latest.environmentID)?.rewardThreshold,
                isBest: home.isBest(latest))
        } else {
            .firstRun(startingWith: firstSpec?.title ?? "Cart Pole")
        }
    }

    var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: runID ?? latest?.environmentID ?? "CartPole")
    }

    var latest: SavedSession? { home.latestSession }

    var unfinishedRun: SavedSession? { home.unfinishedRun(besides: runID) }

    var closeAgent: HomeCloseAgent? {
        home.closeAgent(besides: runID ?? latest?.environmentID)
    }

    var firstSpec: EnvSpec? {
        specs.withoutVersionAliases.first { $0.id.hasPrefix("CartPole") }
    }

    var suggestion: EnvSpec? {
        let shown = runID ?? (home.sessions.isEmpty ? firstSpec?.id : nil)
        return home.suggestion(in: specs, currentRunID: shown)
    }

    func title(for id: String) -> String {
        spec(for: id)?.title ?? vm.runName(for: id)
    }

    private func spec(for id: String) -> EnvSpec? {
        specs.first { $0.id == id }
    }
}
