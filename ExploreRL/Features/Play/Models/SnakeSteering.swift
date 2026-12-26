import Gymnazo

nonisolated struct SnakeSteering {
    private(set) var heading = PlayDirection.right
    private var turns: [PlayDirection] = []

    mutating func turn(to direction: PlayDirection) {
        let last = turns.last ?? heading
        guard turns.count < 2, direction != last, direction != last.opposite else { return }
        turns.append(direction)
    }

    mutating func nextAction() -> Int {
        guard !turns.isEmpty else { return 0 }
        let next = turns.removeFirst()
        let action = (next.rawValue - heading.rawValue + 4) % 4 == 1 ? 1 : 2
        heading = next
        return action
    }
}
