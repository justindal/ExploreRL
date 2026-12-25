import SwiftUI

enum EnvironmentPoster: CaseIterable {
    case cartPole, mountainCar, pendulum, acrobot, drone
    case metroRunner, flappyBird, snake, brickBreaker, twentyFortyEight, fallingBlocks, minesweeper
    case frozenLake, blackjack, taxi, cliffWalking, keyDoor
    case lunarLander, carRacing
    case generic

    init(environmentID: String) {
        self = Self.prefixes.first { environmentID.hasPrefix($0.prefix) }?.poster ?? .generic
    }

    private static let prefixes: [(prefix: String, poster: EnvironmentPoster)] = [
        ("CartPole", .cartPole), ("MountainCar", .mountainCar), ("Pendulum", .pendulum),
        ("Acrobot", .acrobot), ("Drone", .drone), ("MetroRunner", .metroRunner),
        ("FlappyBird", .flappyBird), ("Snake", .snake), ("BrickBreaker", .brickBreaker),
        ("2048", .twentyFortyEight), ("FrozenLake", .frozenLake), ("Blackjack", .blackjack),
        ("Taxi", .taxi), ("CliffWalking", .cliffWalking), ("KeyDoor", .keyDoor),
        ("LunarLander", .lunarLander), ("CarRacing", .carRacing),
        ("FallingBlocks", .fallingBlocks), ("Minesweeper", .minesweeper),
    ]

    var background: Color {
        switch self {
        case .cartPole: Color(hex: 0xF2B653)
        case .mountainCar: Color(hex: 0xB94E32)
        case .pendulum: Color(hex: 0xE9DCC6)
        case .acrobot: Color(hex: 0x1F5E5B)
        case .drone: Color(hex: 0xA9CDE0)
        case .metroRunner: Color(hex: 0x33405E)
        case .flappyBird: Color(hex: 0x9ED8E8)
        case .snake: Color(hex: 0x1E4D3A)
        case .brickBreaker: Color(hex: 0x3B2140)
        case .twentyFortyEight: Color(hex: 0xEFE3D0)
        case .fallingBlocks: Color(hex: 0x2E3566)
        case .minesweeper: Color(hex: 0x123B47)
        case .frozenLake: Color(hex: 0xBFE3F2)
        case .blackjack: Color(hex: 0x1C6146)
        case .taxi: Color(hex: 0xF5CF4B)
        case .cliffWalking: Color(hex: 0xE8A27C)
        case .keyDoor: Color(hex: 0x5A3E6B)
        case .lunarLander: Color(hex: 0x101B42)
        case .carRacing: Color(hex: 0x2B7348)
        case .generic: Color(hex: 0x24559F)
        }
    }

    var sky: Color {
        switch self {
        case .acrobot: Color(hex: 0x2B716C)
        case .frozenLake: Color(hex: 0xE9F6FB)
        case .blackjack: Color(hex: 0x226E51)
        case .keyDoor: Color(hex: 0x3E2A4C)
        case .metroRunner, .carRacing: Color(hex: 0xA3CDE4)
        default: background
        }
    }

    var ink: Color {
        usesDarkInk ? Color(hex: 0x2A1C0A) : .white
    }

    var signal: Color {
        usesDarkInk ? ink : AppColor.signal
    }

    var usesDarkInk: Bool {
        switch self {
        case .cartPole, .pendulum, .drone, .flappyBird, .twentyFortyEight, .frozenLake, .taxi,
            .cliffWalking:
            true
        default:
            false
        }
    }
}
