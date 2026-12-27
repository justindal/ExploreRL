import Foundation
import Synchronization
import Gymnazo

final class TrainingAccumulator: Sendable {

    struct Pending: Sendable {
        var timestep: Int = 0
        var explorationRate: Double?
        var episodes: [(timestep: Int, reward: Double, length: Int)] = []
        var metrics: [(timestep: Int, values: [String: Double])] = []
        var renderSnapshot: (any Sendable)?
        var phase: TrainingPhase?
    }

    private nonisolated static let unlimitedDisplayInterval: Duration = .seconds(1.0 / 60)

    private let state: Mutex<Pending>
    private let tally: Mutex<EpisodeTally>
    private let lastUnlimitedDisplay = Mutex<ContinuousClock.Instant?>(nil)

    nonisolated init(initialTimestep: Int = 0, episodes: EpisodeTally = EpisodeTally()) {
        state = Mutex(Pending(timestep: initialTimestep))
        tally = Mutex(episodes)
    }

    nonisolated var episodes: EpisodeTally { tally.withLock { $0 } }

    nonisolated func recordPhase(_ phase: TrainingPhase) {
        state.withLock { $0.phase = phase }
    }

    nonisolated func recordStep(timestep: Int, explorationRate: Double?) {
        state.withLock {
            $0.timestep = timestep
            $0.phase = .collecting
            if let explorationRate, explorationRate.isFinite {
                $0.explorationRate = explorationRate
            } else {
                $0.explorationRate = nil
            }
        }
    }

    nonisolated func recordEpisode(reward: Double, length: Int) {
        tally.withLock { $0.record(reward) }
        state.withLock {
            let timestep = max(0, $0.timestep + 1)
            $0.episodes.append((timestep: timestep, reward: reward, length: length))
        }
    }

    nonisolated func recordMetrics(_ metrics: [String: Double]) {
        state.withLock {
            let finite = metrics.filter { $0.value.isFinite }
            if !finite.isEmpty {
                $0.metrics.append((timestep: max(0, $0.timestep), values: finite))
            }
        }
    }

    nonisolated func recordSnapshot(_ snapshot: any Sendable) {
        state.withLock {
            $0.renderSnapshot = snapshot
        }
    }

    nonisolated func shouldDisplaySnapshot(
        renderFPS: Int, at time: ContinuousClock.Instant = .now
    ) -> Bool {
        guard renderFPS <= 0 else { return true }
        return lastUnlimitedDisplay.withLock {
            if let last = $0, time - last < Self.unlimitedDisplayInterval { return false }
            $0 = time
            return true
        }
    }

    nonisolated func drain() -> Pending {
        state.withLock {
            let current = $0
            $0.episodes = []
            $0.metrics = []
            $0.renderSnapshot = nil
            $0.phase = nil
            return current
        }
    }

    nonisolated func reset() {
        state.withLock { $0 = Pending() }
        tally.withLock { $0 = EpisodeTally() }
    }
}
