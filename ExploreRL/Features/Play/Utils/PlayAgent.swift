import Foundation
import Gymnazo

nonisolated enum PlayAgent: Sendable {
    case dqn(DQN)
    case ppo(PPO)

    @MainActor
    static func load(_ session: SavedSession, checkpointDirectory: URL? = nil) async throws -> PlayAgent {
        try SessionCompatibility.validate(session)
        let directory =
            checkpointDirectory ?? SessionStorage.shared.checkpointDirectory(for: session.id)
        let environment = try await Gymnazo.make(session.environmentID)
        switch session.algorithmType {
        case .dqn:
            return .dqn(try await DQN.load(from: directory, env: environment, includeBuffer: false))
        case .ppo:
            return .ppo(try await PPO.load(from: directory, env: environment))
        case .qLearning, .sarsa, .sac, .td3:
            throw TrainError.invalidConfiguration(
                "\(session.algorithmType.rawValue) agents can't play \(session.environmentID).")
        }
    }

    func action(for frame: PlayFrame) async throws -> Int {
        let action =
            switch self {
            case .dqn(let agent):
                try await agent.act(observation: frame.observation, actionMask: frame.actionMask)
            case .ppo(let agent):
                try await agent.act(observation: frame.observation, actionMask: frame.actionMask)
            }
        guard case .discrete(let value) = action else {
            throw GymnazoError.invalidAction("The agent chose a move this game doesn't have.")
        }
        return value
    }
}
