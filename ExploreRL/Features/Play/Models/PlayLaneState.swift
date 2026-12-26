import Foundation
import Gymnazo

struct PlayLaneState {
    enum Ending: Equatable {
        case gameOver
        case stuck
        case stepLimit
    }

    private(set) var frame: PlayFrame
    private(set) var previousPicture: PlayPicture
    private(set) var steppedAt = Date.distantPast
    private(set) var stepLength = 0.0
    private(set) var tiles: SlidingTiles
    private(set) var moves: [UInt8] = []
    private(set) var ending: Ending?
    private var stepsWithoutPoint = 0

    init(_ frame: PlayFrame) {
        self.frame = frame
        previousPicture = frame.picture
        tiles = if case .tiles(let board) = frame.picture { SlidingTiles(board.tiles) } else { SlidingTiles() }
    }

    var score: Int { frame.score }
    var isOver: Bool { ending != nil }

    mutating func advance(to next: PlayFrame, action: Int, at date: Date, stepLength: Double) {
        stepsWithoutPoint = next.score > score ? 0 : stepsWithoutPoint + 1
        previousPicture = frame.picture
        frame = next
        steppedAt = date
        self.stepLength = stepLength
        moves.append(UInt8(action))
        if case .tiles(let board) = next.picture, let direction = PlayDirection(rawValue: action) {
            tiles.slide(direction, to: board.tiles)
        }
        if next.isOver { ending = .gameOver }
    }

    mutating func applyAgentLimits(for game: PlayGame) {
        guard ending == nil else { return }
        if let limit = game.agentStepsWithoutPoint, stepsWithoutPoint >= limit {
            ending = .stuck
        } else if moves.count >= game.agentStepLimit {
            ending = .stepLimit
        }
    }

    func progress(at date: Date) -> Double {
        guard stepLength > 0 else { return 1 }
        return min(1, max(0, date.timeIntervalSince(steppedAt) / stepLength))
    }
}
