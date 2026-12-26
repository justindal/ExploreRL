import Foundation

struct PracticeRun {
    private(set) var position = 0.0
    private(set) var angle = 0.12
    private(set) var falls = 0
    private var velocity = 0.0
    private var spin = 0.0
    private var elapsed = 0.0
    private var restingTime = 0.0

    private static let step = 1.0 / 120
    private static let fallenAngle = 1.35
    private static let gravity = 6.0

    static func pose(practice: Double) -> PracticeRun {
        var run = PracticeRun()
        run.angle = (1 - practice) * 0.9
        return run
    }

    mutating func advance(by duration: Double, practice: Double) {
        for _ in 0..<Int((min(duration, 0.1) / Self.step).rounded()) {
            advanceStep(practice: practice)
        }
    }

    private mutating func advanceStep(practice: Double) {
        guard restingTime <= 0 else {
            restingTime -= Self.step
            if restingTime <= 0 { restart() }
            return
        }
        elapsed += Self.step
        let push = force(practice: practice)
        velocity += push * Self.step
        position += velocity * Self.step
        spin += (Self.gravity * sin(angle) - push * cos(angle)) * Self.step
        angle += spin * Self.step
        if abs(angle) >= Self.fallenAngle || abs(position) > 1.7 {
            angle = min(max(angle, -Self.fallenAngle), Self.fallenAngle)
            falls += 1
            restingTime = 0.45
        }
    }

    private func force(practice: Double) -> Double {
        let correction = 32.7 * angle + 13.3 * spin + 2.7 * position + 5.3 * velocity
        let wander = sin(elapsed * 2.3) + sin(elapsed * 3.7 + 1)
        return practice * practice * correction + (1.15 - practice) * 1.6 * wander
    }

    private mutating func restart() {
        position = 0
        velocity = 0
        spin = 0
        angle = falls.isMultiple(of: 2) ? 0.12 : -0.12
    }
}

enum PracticeCurve {
    static func reward(at practice: Double) -> Double {
        let trend = 1 / (1 + exp(-9 * (practice - 0.52)))
        let noise = sin(practice * 34) * 0.045 + sin(practice * 71) * 0.025
        return min(1, max(0, trend + noise * (1 - practice * 0.7)))
    }
}
