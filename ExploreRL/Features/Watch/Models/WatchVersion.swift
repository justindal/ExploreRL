import Foundation

/// One of the versions of an agent that can play side by side.
struct WatchVersion: Identifiable, Hashable {
    enum Stage: Hashable {
        case untrained
        case partial(Double)
        case latest
        case finished
    }

    let step: Int
    let checkpoint: URL
    let stage: Stage

    var id: Int { step }

    var title: String {
        switch stage {
        case .untrained: "Untrained"
        case .partial(let share): "\(Self.percent(share)) trained"
        case .latest: "Latest"
        case .finished: "Finished"
        }
    }

    var shortTitle: String {
        switch stage {
        case .untrained: "Start"
        case .partial(let share): Self.percent(share)
        case .latest: "Latest"
        case .finished: "End"
        }
    }

    var stepText: String { step == 1 ? "1 step" : "\(step.formatted()) steps" }

    private static func percent(_ share: Double) -> String {
        max(0.01, share).formatted(.percent.precision(.fractionLength(0)))
    }
}

extension SavedSession {
    /// Every version of the agent in the order it learned, the agent itself last.
    func watchVersions(in storage: SessionStorage = .shared) -> [WatchVersion] {
        let folder = storage.folder(for: id)
        let finalStep = results.currentTimestep
        let earlier = LearningVersion.list(in: folder.versions)
            .filter { $0.step < finalStep }
            .map { version in
                WatchVersion(
                    step: version.step, checkpoint: version.checkpoint,
                    stage: version.step == 0
                        ? .untrained : .partial(Double(version.step) / Double(finalStep)))
            }
        let last = WatchVersion(
            step: finalStep, checkpoint: folder.checkpoint,
            stage: results.hasFinished(totalTimesteps: trainingConfig.totalTimesteps)
                ? .finished : .latest)
        return earlier + [last]
    }

    func canBeWatched(in storage: SessionStorage = .shared) -> Bool {
        watchVersions(in: storage).count > 1
    }
}
