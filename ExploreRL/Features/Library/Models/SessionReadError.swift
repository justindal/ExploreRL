import Foundation

nonisolated enum SessionReadError: LocalizedError, Equatable {
    case missingDetails
    case damagedDetails
    case damagedCharts
    case newerVersion
    case unavailable

    init(reading error: any Error) {
        self =
            switch error {
            case let error as SessionReadError: error
            case is DecodingError: .damagedDetails
            default: .unavailable
            }
    }

    var errorDescription: String? {
        switch self {
        case .missingDetails: "The file that describes this agent is missing."
        case .damagedDetails: "The file that describes this agent is damaged."
        case .damagedCharts: "The training charts for this agent can't be read."
        case .newerVersion:
            "This agent was saved by a newer version of ExploreRL. Update the app to open it."
        case .unavailable: "The files for this agent can't be opened right now."
        }
    }
}

nonisolated struct SessionImportError: LocalizedError {
    let imported: Int
    let failed: Int

    var errorDescription: String? {
        let agents = imported == 1 ? "1 agent was" : "\(imported.formatted()) agents were"
        return "\(agents) imported. \(failed.formatted()) couldn't be read."
    }
}
