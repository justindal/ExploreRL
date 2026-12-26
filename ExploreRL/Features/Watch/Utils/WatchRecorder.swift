import Foundation
import Gymnazo

enum WatchRecorder {
    /// Lets a version of an agent play one episode and records it in `clip`.
    static func record(
        _ version: WatchVersion, of session: SavedSession, seed: UInt64, in clip: WatchClip
    ) async throws {
        try SessionCompatibility.validate(session)
        do {
            let environment = RecordingEnv(
                base: try await SessionEnvironment.make(for: session, seed: seed), clip: clip,
                recordsActions: session.environmentID == MetroRunnerSettings.id)
            let agent = try await SessionAgent.load(
                session.algorithmType, from: version.checkpoint, env: environment)
            try Task.checkCancellation()
            try await agent.evaluate(
                episodes: 1,
                callbacks: EvaluateCallbacks(
                    onStep: { @Sendable in !Task.isCancelled && clip.ending == nil }))
        } catch {
            throw SessionCompatibility.explain(error, loading: session)
        }
        try Task.checkCancellation()
    }

    static func stepsPerSecond(for session: SavedSession) async -> Double {
        let spec = await Gymnazo.registry()[session.environmentID]
        return WatchSpeed.stepsPerSecond(for: session, renderFPS: spec?.metadata.renderFPS)
    }
}
