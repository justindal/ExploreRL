import Foundation

nonisolated enum SessionCompatibilityIssue: Equatable, Sendable {
    case newerApp
    case olderEnvironment
    case damagedFiles

    var message: String {
        switch self {
        case .newerApp:
            "Update ExploreRL to open this agent."
        case .olderEnvironment:
            "This agent was made with an older version of its environment, so it can't run any more. Train a new agent instead."
        case .damagedFiles:
            "Some of this agent's files are missing or damaged, so it can't run."
        }
    }
}

nonisolated struct SessionCompatibilityError: LocalizedError {
    let issue: SessionCompatibilityIssue
    var underlyingError: (any Error)?

    var errorDescription: String? { issue.message }
}
