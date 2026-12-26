import Gymnazo

enum WatchSpeed {
    static let maximumSeconds = 60.0
    static let bufferSeconds = 0.75

    /// How many of the agent's steps make up a second in the environment's own time.
    static func stepsPerSecond(
        for session: SavedSession, renderFPS: Int?
    ) -> Double {
        if session.environmentID == MetroRunnerSettings.id {
            return 60 / Double(max(1, session.envSettings["frame_skip"]?.intValue ?? 4))
        }
        let wrappers = ObservationWrappers.settings(
            for: session.environmentID, values: session.envSettings)
        return Double(max(1, renderFPS ?? 30)) / Double(wrappers?.frameSkip ?? 1)
    }
}
