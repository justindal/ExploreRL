import Foundation

struct TrainingTiming: Sendable, Equatable {
    var startedAt: Date
    var pausedAt: Date?
    var pausedDuration: TimeInterval
    var initialTimestep: Int
    var previousElapsed: TimeInterval
    private var speedMark: SpeedMark?

    private struct SpeedMark: Equatable {
        var step: Int
        var elapsed: TimeInterval?
    }

    init(startedAt: Date, initialTimestep: Int = 0, previousElapsed: TimeInterval = 0) {
        self.startedAt = startedAt
        self.pausedAt = nil
        self.pausedDuration = 0
        self.initialTimestep = initialTimestep
        self.previousElapsed = previousElapsed
    }

    mutating func pause(at date: Date) {
        guard pausedAt == nil else { return }
        pausedAt = date
    }

    mutating func resume(at date: Date) {
        if let pausedAt {
            pausedDuration += date.timeIntervalSince(pausedAt)
        }
        pausedAt = nil
    }

    mutating func markSpeed(atStep step: Int) {
        speedMark = SpeedMark(step: step)
    }

    var isWaitingForStep: Bool { speedMark.map { $0.elapsed == nil } ?? false }

    mutating func noteStep(_ step: Int, now: Date) {
        guard isWaitingForStep, let speedMark, step > speedMark.step else { return }
        self.speedMark = SpeedMark(step: step, elapsed: activeElapsed(now: now))
    }

    func recentPace(atStep step: Int, now: Date) -> (steps: Int, elapsed: TimeInterval)? {
        guard let speedMark, let start = speedMark.elapsed else { return nil }
        let elapsed = activeElapsed(now: now) - start
        guard elapsed >= 5, step > speedMark.step else { return nil }
        return (step - speedMark.step, elapsed)
    }

    func activeElapsed(now: Date) -> TimeInterval {
        let pausedNow = pausedAt.map { now.timeIntervalSince($0) } ?? 0
        return max(0, previousElapsed + now.timeIntervalSince(startedAt) - pausedDuration - pausedNow)
    }
}
