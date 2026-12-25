import Foundation
import Gymnazo

extension GymnazoError: @retroactive LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidConfiguration(let message), .invalidAction(let message),
            .invalidState(let message), .operationFailed(let message), .invalidMap(let message):
            message
        case .unregisteredEnvironment(let id):
            "The environment \(id) isn't available."
        case .invalidMaxEpisodeSteps(let steps):
            "The maximum episode length must be positive, got \(steps)."
        default:
            nil
        }
    }
}
