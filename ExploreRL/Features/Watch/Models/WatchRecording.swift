import Foundation

/// The finished episodes of the versions that played from one start.
struct WatchRecording {
    struct Lane {
        let version: WatchVersion
        let clip: WatchClip
    }

    let session: SavedSession
    let seed: UInt64
    let stepsPerSecond: Double
    let lanes: [Lane]
}
