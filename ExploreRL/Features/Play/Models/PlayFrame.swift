import Gymnazo

nonisolated enum PlayPicture: Equatable, Sendable {
    case flappyBird(FlappyBirdSnapshot)
    case snake(SnakeSnapshot)
    case tiles(TwentyFortyEightSnapshot)

    init?(_ output: RenderOutput?) {
        guard case .other(let snapshot) = output else { return nil }
        switch snapshot {
        case let snapshot as FlappyBirdSnapshot: self = .flappyBird(snapshot)
        case let snapshot as SnakeSnapshot: self = .snake(snapshot)
        case let snapshot as TwentyFortyEightSnapshot: self = .tiles(snapshot)
        default: return nil
        }
    }

    var score: Int {
        switch self {
        case .flappyBird(let snapshot): snapshot.score
        case .snake(let snapshot): snapshot.score
        case .tiles(let snapshot): snapshot.score
        }
    }
}

nonisolated struct PlayFrame: Sendable {
    let picture: PlayPicture
    let observation: [Float]
    let actionMask: [Bool]?
    let isOver: Bool

    var score: Int { picture.score }

    func allows(_ action: Int) -> Bool {
        guard let actionMask else { return true }
        return actionMask.indices.contains(action) && actionMask[action]
    }
}
