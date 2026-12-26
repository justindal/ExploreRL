import Foundation
import Gymnazo
import os

/// Decides whether the app can run a saved agent.
///
/// Call ``validate(_:)`` before loading a checkpoint and ``explain(_:loading:)`` with any error from
/// loading it.
nonisolated enum SessionCompatibility {
    private static let logger = Logger(subsystem: "ExploreRL", category: "Agents")

    /// The known reason that the agent can't run, or `nil` when it can be tried.
    static func issue(with session: SavedSession) -> SessionCompatibilityIssue? {
        guard let recorded = EnvironmentVersion.recorded(in: session) else { return nil }
        let current = EnvironmentVersion.current(for: session.environmentID)
        guard recorded != current else { return nil }
        return recorded > current ? .newerApp : .olderEnvironment
    }

    static func validate(_ session: SavedSession) throws {
        if let issue = issue(with: session) { throw SessionCompatibilityError(issue: issue) }
    }

    /// Replaces an error from loading the agent's checkpoint with one that says what to do.
    ///
    /// Errors that don't come from the agent, such as a cancellation, are returned unchanged.
    static func explain(_ error: any Error, loading session: SavedSession) -> any Error {
        guard let issue = issue(behind: error, loading: session) else { return error }
        logger.error("Loading \(session.id) failed: \(String(reflecting: error), privacy: .public)")
        return SessionCompatibilityError(issue: issue, underlyingError: error)
    }

    private static func issue(
        behind error: any Error, loading session: SavedSession
    ) -> SessionCompatibilityIssue? {
        switch error {
        case is CancellationError, is SessionCompatibilityError,
            GymnazoError.unsupportedPlatform:
            nil
        case GymnazoError.unregisteredEnvironment:
            .newerApp
        case _ where isFromNewerRelease(session):
            .newerApp
        case PersistenceError.missingFile:
            .damagedFiles
        case is PersistenceError, is GymnazoError, is TrainError:
            if session.gymnazoVersion != GymnazoRelease.version {
                .olderEnvironment
            } else {
                error is GymnazoError ? nil : .damagedFiles
            }
        default:
            .damagedFiles
        }
    }

    private static func isFromNewerRelease(_ session: SavedSession) -> Bool {
        isNewer(session.appVersion, than: AppRelease.version)
            || isNewer(session.gymnazoVersion, than: GymnazoRelease.version)
    }

    private static func isNewer(_ version: String?, than current: String?) -> Bool {
        guard let version, let current else { return false }
        return version.compare(current, options: .numeric) == .orderedDescending
    }
}
