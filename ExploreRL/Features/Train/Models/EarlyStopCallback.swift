import Foundation
import Gymnazo
import Synchronization

/// The conditions of a running agent. They can change while it trains.
nonisolated final class EarlyStopMonitor: Sendable {
    private struct State {
        var rule: EarlyStopRule?
        var tracker = EarlyStopTracker(TrainingState())
        var stop: EarlyStop?
    }

    private let state = Mutex(State())

    var stop: EarlyStop? { state.withLock { $0.stop } }

    func follow(_ rule: EarlyStopRule?, from training: TrainingState) {
        let tracker = rule.map { _ in EarlyStopTracker(training) }
        state.withLock {
            $0.rule = rule
            if let tracker { $0.tracker = tracker }
        }
    }

    func shouldStop(at step: Int, episodes: EpisodeTally, trainingSeconds: TimeInterval) -> Bool {
        state.withLock {
            if $0.stop != nil { return true }
            guard let rule = $0.rule,
                let reason = $0.tracker.reason(
                    toStopAt: step, episodes: episodes, trainingSeconds: trainingSeconds, rule: rule)
            else { return false }
            $0.stop = $0.tracker.stop(for: reason, at: step, trainingSeconds: trainingSeconds)
            return true
        }
    }
}

/// Ends the run as soon as one of its conditions is met.
nonisolated final class EarlyStopCallback: Callback {
    private let monitor: EarlyStopMonitor
    private let previousSeconds: TimeInterval
    private let episodes: @Sendable () -> EpisodeTally
    private let start = ContinuousClock.now

    init(
        monitor: EarlyStopMonitor, previousSeconds: TimeInterval,
        episodes: @escaping @Sendable () -> EpisodeTally
    ) {
        self.monitor = monitor
        self.previousSeconds = previousSeconds
        self.episodes = episodes
    }

    func onStep(locals: CallbackLocals) -> Bool {
        !monitor.shouldStop(
            at: locals.numTimesteps, episodes: episodes(),
            trainingSeconds: previousSeconds + (ContinuousClock.now - start) / .seconds(1))
    }
}
