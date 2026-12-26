import Foundation
import Gymnazo

nonisolated enum PlayGame: String, CaseIterable, Codable, Identifiable, Sendable {
    case flappyBird = "FlappyBird"
    case snake = "Snake"
    case twentyFortyEight = "2048"

    var id: String { rawValue }

    init?(environmentID: String) {
        self.init(rawValue: environmentID)
    }

    var title: String {
        switch self {
        case .flappyBird: "Flappy Bird"
        case .snake: "Snake"
        case .twentyFortyEight: "2048"
        }
    }

    var usesTimer: Bool { self != .twentyFortyEight }

    func stepsPerSecond(at speed: PlaySpeed) -> Double {
        switch (self, speed) {
        case (.flappyBird, .easy): 22
        case (.flappyBird, .normal): 30
        case (.flappyBird, .fast): 40
        case (.snake, .easy): 5
        case (.snake, .normal): 8
        case (.snake, .fast): 12
        case (.twentyFortyEight, _): 8
        }
    }

    var agentStepLimit: Int { 10_000 }

    var agentStepsWithoutPoint: Int? {
        self == .snake ? 288 : nil
    }

    func points(_ score: Int) -> String {
        switch self {
        case .flappyBird: score == 1 ? "1 pipe" : "\(score.formatted()) pipes"
        case .snake: score == 1 ? "1 apple" : "\(score.formatted()) apples"
        case .twentyFortyEight: score == 1 ? "1 point" : "\(score.formatted()) points"
        }
    }

    func makeEnvironment() -> any Env {
        switch self {
        case .flappyBird: FlappyBird(renderMode: .human)
        case .snake: Snake(renderMode: .human)
        case .twentyFortyEight: TwentyFortyEight(renderMode: .human)
        }
    }
}
