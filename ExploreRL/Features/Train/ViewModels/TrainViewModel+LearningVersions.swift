import Foundation
import Gymnazo

extension TrainViewModel {
    /// Starts collecting versions of a new run. A run that continues keeps the ones it has.
    func beginLearningVersions(for id: String) {
        if trainingState(for: id).currentTimestep == 0 { learningVersions[id] = nil }
        guard learningVersions[id] == nil else { return }
        learningVersions[id] = storage.makeLearningVersions()
    }

    func restoreLearningVersions(of session: SavedSession) {
        let saved = LearningVersions(savedIn: storage.folder(for: session.id))
        let versions = storage.makeLearningVersions()
        versions.replace(with: saved, before: session.results.currentTimestep)
        learningVersions[session.environmentID] = versions
    }

    func versionCallback(for id: String) -> sending [any Callback] {
        guard let versions = learningVersions[id] else { return [] }
        return [
            LearningVersionCallback(
                versions: versions, totalTimesteps: trainingConfig(for: id).totalTimesteps)
        ]
    }
}
