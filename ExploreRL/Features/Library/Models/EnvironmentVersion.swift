/// The version of each environment's observations, actions and rules.
///
/// Raise an environment's number only when agents trained before the change no longer make sense.
/// Agents that recorded a different number can't run.
nonisolated enum EnvironmentVersion {
    private static let changed = [
        MetroRunnerSettings.id: 5,
        "CarRacing": 2,
        "CarRacingDiscrete": 2,
    ]

    static func current(for environmentID: String) -> Int {
        changed[environmentID] ?? 1
    }

    /// The version the agent was trained on, or `nil` when it was saved without one.
    ///
    /// Metro Run agents recorded an observation version before environments had versions, so its
    /// number carries on from there.
    static func recorded(in session: SavedSession) -> Int? {
        if let version = session.environmentVersion { return version }
        guard session.environmentID == MetroRunnerSettings.id else { return nil }
        return session.observationVersion ?? 1
    }

    /// The version of an agent that was saved without one, when its checkpoint gives it away.
    ///
    /// Before Gymnazo 0.16, both car racing environments steered differently and gave agents a blank
    /// picture during training. Checkpoints from then have no optimizer state.
    static func inferred(for environmentID: String, hasOptimizerState: Bool) -> Int? {
        guard !hasOptimizerState, environmentID.hasPrefix("CarRacing") else { return nil }
        return 1
    }
}
