import Foundation

enum NetworkPart: CaseIterable {
    case actor
    case critics

    var title: String {
        switch self {
        case .actor: "Actor"
        case .critics: "Critics"
        }
    }

    static func parts(of algorithm: AlgorithmType) -> [NetworkPart] {
        switch algorithm {
        case .sac, .td3: allCases
        case .qLearning, .sarsa, .dqn, .ppo: []
        }
    }
}

extension TrainingConfig {
    func layers(of part: NetworkPart) -> [Int] {
        switch algorithm {
        case .qLearning, .sarsa: []
        case .dqn: dqn.netArch
        case .ppo: ppo.netArch
        case .sac: part == .critics && sac.useSeparateNetworks ? sac.criticNetArch : sac.netArch
        case .td3: td3.netArch
        }
    }

    mutating func setLayers(_ layers: [Int], of part: NetworkPart) {
        switch algorithm {
        case .qLearning, .sarsa: break
        case .dqn: dqn.netArch = layers
        case .ppo: ppo.netArch = layers
        case .sac:
            if part == .critics {
                sac.criticNetArch = layers
            } else {
                sac.netArch = layers
            }
        case .td3: td3.netArch = layers
        }
    }
}
