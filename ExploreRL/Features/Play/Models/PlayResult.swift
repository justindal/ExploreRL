import Foundation

struct PlayResult: Equatable {
    enum Verdict: Equatable {
        case solo
        case waiting
        case won
        case lost
        case tied
    }

    let game: PlayGame
    let score: Int
    let previousBest: Int?
    let agentScore: Int?
    let isAgentPlaying: Bool

    var verdict: Verdict {
        guard let agentScore else { return .solo }
        if agentScore > score { return .lost }
        if isAgentPlaying { return .waiting }
        return agentScore == score ? .tied : .won
    }

    var isNewBest: Bool { score > (previousBest ?? 0) }

    var title: String {
        switch verdict {
        case .solo: isNewBest ? "New best" : game.points(score)
        case .waiting: "Your agent is still going"
        case .won: "You win"
        case .lost: "Your agent wins"
        case .tied: "It's a tie"
        }
    }

    var detail: String {
        switch verdict {
        case .solo:
            if isNewBest {
                previousBest.map { "\(game.points(score)), up from \($0.formatted())" } ?? game.points(score)
            } else {
                "Your best is \((previousBest ?? 0).formatted())"
            }
        case .waiting:
            agentScore == score
                ? "One more and it passes you" : "It needs \(game.points(score - (agentScore ?? 0) + 1)) more to beat you"
        case .won, .lost:
            "By \(game.points(abs(score - (agentScore ?? 0))))\(isNewBest ? ", and it's your new best" : "")"
        case .tied:
            "You both got \(game.points(score))"
        }
    }
}
