import Foundation
import Gymnazo

/// An agent that was loaded from a checkpoint to play, not to train.
nonisolated enum SessionAgent: Sendable {
    case tabular(TabularAgent)
    case dqn(DQN)
    case ppo(PPO)
    case sac(SAC)
    case td3(TD3)

    @MainActor
    static func load(_ session: SavedSession, from checkpoint: URL) async throws -> SessionAgent {
        try await load(
            session.algorithmType, from: checkpoint, env: SessionEnvironment.make(for: session))
    }

    static func load(
        _ algorithm: AlgorithmType, from checkpoint: URL, env: sending any Env
    ) async throws -> SessionAgent {
        switch algorithm {
        case .qLearning, .sarsa:
            .tabular(try TabularAgent.load(from: checkpoint, env: env))
        case .dqn:
            .dqn(try await DQN.load(from: checkpoint, env: env, includeBuffer: false))
        case .ppo:
            .ppo(try await PPO.load(from: checkpoint, env: env))
        case .sac:
            .sac(try await SAC.load(from: checkpoint, env: env, includeBuffer: false))
        case .td3:
            .td3(try await TD3.load(from: checkpoint, env: env, includeBuffer: false))
        }
    }

    @discardableResult
    func evaluate(
        episodes: Int, callbacks: EvaluateCallbacks? = nil
    ) async throws -> EvaluationResult {
        switch self {
        case .tabular(let agent):
            try await agent.evaluate(episodes: episodes, callbacks: callbacks)
        case .dqn(let agent): try await agent.evaluate(episodes: episodes, callbacks: callbacks)
        case .ppo(let agent): try await agent.evaluate(episodes: episodes, callbacks: callbacks)
        case .sac(let agent): try await agent.evaluate(episodes: episodes, callbacks: callbacks)
        case .td3(let agent): try await agent.evaluate(episodes: episodes, callbacks: callbacks)
        }
    }
}
