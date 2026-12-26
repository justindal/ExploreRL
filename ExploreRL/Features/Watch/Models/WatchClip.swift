import Foundation
import Synchronization

nonisolated struct WatchFrame: Sendable {
    let picture: any Sendable
    let score: Double
}

nonisolated enum WatchEnding: Equatable, Sendable {
    case over
    case timeLimit
    case cut
}

/// What one version of an agent did in one episode.
///
/// The agent adds frames while the screen already plays the first ones.
nonisolated final class WatchClip: Sendable {
    private struct Recording {
        var frames: [WatchFrame] = []
        var actions: [Int] = []
        var position = 0
        var ending: WatchEnding?
    }

    private let limit: Int
    private let recording = Mutex(Recording())

    init(limit: Int) {
        self.limit = max(2, limit)
    }

    var count: Int { recording.withLock { $0.frames.count } }
    var ending: WatchEnding? { recording.withLock { $0.ending } }
    var actions: [Int] { recording.withLock { $0.actions } }

    /// The frame at `index`, or the last one before it.
    func frame(at index: Int) -> WatchFrame? {
        recording.withLock { recording in
            guard !recording.frames.isEmpty else { return nil }
            return recording.frames[min(max(0, index), recording.frames.count - 1)]
        }
    }

    /// Prepares for an episode that repeats the frames from before an interruption.
    func restart() {
        recording.withLock {
            guard $0.ending == nil else { return }
            $0.position = 0
        }
    }

    /// Adds a frame and returns whether there is room for another one.
    @discardableResult
    func add(_ frame: WatchFrame, action: Int? = nil, ending: WatchEnding? = nil) -> Bool {
        recording.withLock { recording in
            guard recording.ending == nil else { return false }
            if recording.position == recording.frames.count {
                recording.frames.append(frame)
                if let action { recording.actions.append(action) }
            }
            recording.position += 1
            if let ending {
                recording.ending = ending
            } else if recording.position >= limit {
                recording.ending = .cut
            }
            return recording.ending == nil
        }
    }
}
