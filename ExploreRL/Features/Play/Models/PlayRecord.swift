import Foundation

nonisolated struct PlayRecord: Codable, Equatable, Identifiable, Sendable {
    struct Opponent: Codable, Equatable, Sendable {
        let sessionID: UUID
        let name: String
        var score: Int
        var moves: Data
        var hasFinished: Bool
    }

    let id: UUID
    let game: PlayGame
    let speed: PlaySpeed
    let seed: UInt64
    let playedAt: Date
    let score: Int
    let moves: Data
    var opponent: Opponent?
}
