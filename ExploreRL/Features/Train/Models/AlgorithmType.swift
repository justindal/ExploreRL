//
//  AlgorithmType.swift
//  ExploreRL
//

import Foundation

nonisolated enum AlgorithmType: String, CaseIterable, Identifiable, Codable {
    case qLearning = "Q-Learning"
    case sarsa = "SARSA"
    case dqn = "DQN"
    case ppo = "PPO"
    case sac = "SAC"
    case td3 = "TD3"

    var id: String { rawValue }

    var summary: String {
        switch self {
        case .qLearning: "Learns from the best next move"
        case .sarsa: "Learns from the move it really takes"
        case .dqn: "Learns from a memory of past steps"
        case .ppo: "Learns from each fresh batch of steps"
        case .sac: "Rewards itself for trying new moves"
        case .td3: "Checks itself with a pair of critics"
        }
    }

    var isTabular: Bool {
        switch self {
        case .qLearning, .sarsa:
            return true
        case .dqn, .ppo, .sac, .td3:
            return false
        }
    }

    var requiresDiscreteActions: Bool {
        switch self {
        case .qLearning, .sarsa, .dqn:
            return true
        case .ppo, .sac, .td3:
            return false
        }
    }

    var requiresContinuousActions: Bool {
        switch self {
        case .sac, .td3:
            return true
        default:
            return false
        }
    }

    var requiresDiscreteObservations: Bool {
        isTabular
    }
}
