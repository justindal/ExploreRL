import Foundation

/// How often a run keeps a checkpoint to go back to.
nonisolated struct CheckpointSettings: Equatable, Codable, Sendable {
    static let counts = [20, 10, 5]

    var isOn = false
    var count = 10

    func interval(totalTimesteps: Int) -> Int {
        max(1, totalTimesteps / max(1, count))
    }
}
