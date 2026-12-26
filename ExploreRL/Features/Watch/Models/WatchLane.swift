import Foundation

/// What one of the panels shows.
struct WatchLane: Identifiable {
    let position: Int
    let version: WatchVersion
    var frame: WatchFrame?
    var ending: WatchEnding?
    var length = 0
    var failure: String?

    var id: Int { position }

    init(
        position: Int, version: WatchVersion, clip: WatchClip?, index: Int, failure: String? = nil
    ) {
        self.position = position
        self.version = version
        self.failure = failure
        guard let clip else { return }
        length = clip.count
        frame = clip.frame(at: index)
        ending = index >= length - 1 ? clip.ending : nil
    }

    var message: String? {
        if let failure { return failure }
        return switch ending {
        case .over: "Over in \(max(1, length - 1).formatted()) \(length == 2 ? "step" : "steps")"
        case .timeLimit: "Reached the time limit"
        case .cut: "Still going"
        case nil: nil
        }
    }

    var isDone: Bool { ending != nil || failure != nil }
}
