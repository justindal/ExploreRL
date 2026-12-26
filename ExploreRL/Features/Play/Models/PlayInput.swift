import CoreGraphics

nonisolated enum PlayDirection: Int, CaseIterable, Sendable {
    case up, right, down, left

    var opposite: PlayDirection {
        switch self {
        case .up: .down
        case .right: .left
        case .down: .up
        case .left: .right
        }
    }

    var title: String {
        switch self {
        case .up: "Up"
        case .right: "Right"
        case .down: "Down"
        case .left: "Left"
        }
    }

    init?(swipe translation: CGSize, minimum: CGFloat) {
        let (x, y) = (translation.width, translation.height)
        guard max(abs(x), abs(y)) >= minimum else { return nil }
        self = abs(x) > abs(y) ? (x > 0 ? .right : .left) : (y > 0 ? .down : .up)
    }
}

nonisolated enum PlayInput: Equatable, Sendable {
    case tap
    case move(PlayDirection)
}
