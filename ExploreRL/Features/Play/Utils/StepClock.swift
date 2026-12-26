import Foundation

struct StepClock {
    private var due = ContinuousClock.now

    mutating func waitForNextStep(every seconds: Double) async throws -> Date {
        due += .seconds(seconds)
        let now = ContinuousClock.now
        if due < now - .seconds(seconds * 2) { due = now }
        try await Task.sleep(until: due, tolerance: .milliseconds(1), clock: .continuous)
        let late = ContinuousClock.now - due
        return Date.now.addingTimeInterval(-(late / .seconds(1)))
    }
}
