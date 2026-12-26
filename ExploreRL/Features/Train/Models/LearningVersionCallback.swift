import Foundation
import Gymnazo
import os

/// Keeps a version of the agent at a few points of its training.
nonisolated final class LearningVersionCallback: Callback {
    private static let log = Logger(subsystem: "ExploreRL", category: "LearningVersions")

    private let versions: LearningVersions
    private let totalTimesteps: Int
    private var nextCapture: Int?
    private var agent: TrainingAgent?

    init(versions: LearningVersions, totalTimesteps: Int) {
        self.versions = versions
        self.totalTimesteps = totalTimesteps
    }

    func onAttach(to agent: TrainingAgent) {
        self.agent = agent
    }

    func onTrainingStart(locals: CallbackLocals) {
        nextCapture = versions.nextCapture(
            from: locals.numTimesteps, totalTimesteps: totalTimesteps)
        captureIfNeeded(at: locals.numTimesteps)
    }

    func onStep(locals: CallbackLocals) -> Bool {
        captureIfNeeded(at: locals.numTimesteps)
        return true
    }

    private func captureIfNeeded(at step: Int) {
        guard let agent, let nextCapture, step >= nextCapture else { return }
        do {
            try versions.capture(at: step, totalTimesteps: totalTimesteps, save: agent.save)
        } catch {
            Self.log.error(
                "Keeping a version failed: \(String(reflecting: error), privacy: .public)")
        }
        self.nextCapture = LearningMilestones(totalTimesteps: totalTimesteps).next(after: step)
    }
}
