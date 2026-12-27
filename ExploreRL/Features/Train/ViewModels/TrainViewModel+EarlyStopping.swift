import Foundation
import Gymnazo

extension TrainViewModel {
    func environmentGoal(for id: String) -> Double? { env(for: id)?.spec?.rewardThreshold }

    func beginEarlyStopping(for id: String) {
        earlyStopMonitors[id] = EarlyStopMonitor()
        syncEarlyStopRule(for: id)
    }

    func changeEarlyStopping(for id: String, _ change: (inout EarlyStopSettings) -> Void) {
        guard canChangeLiveView(for: id) else { return }
        var config = trainingConfig(for: id)
        change(&config.earlyStopping)
        guard config != trainingConfig(for: id) else { return }
        trainingConfigs[id] = config
        syncEarlyStopRule(for: id)
    }

    private func syncEarlyStopRule(for id: String) {
        guard let monitor = earlyStopMonitors[id] else { return }
        let config = trainingConfig(for: id)
        flushAccumulator(for: id)
        monitor.follow(
            EarlyStopRule(
                config.earlyStopping, environmentGoal: environmentGoal(for: id),
                totalTimesteps: config.totalTimesteps),
            from: trainingState(for: id))
    }

    func earlyStopCallback(for id: String) -> sending [any Callback] {
        guard let monitor = earlyStopMonitors[id], let accumulator = accumulators[id] else {
            return []
        }
        return [
            EarlyStopCallback(
                monitor: monitor, previousSeconds: activeTrainingElapsed(for: id),
                episodes: { accumulator.episodes })
        ]
    }

    /// Marks the run as finished, and keeps the reason if a condition ended it.
    func completeRun(for id: String) {
        flushAccumulator(for: id)
        let stop = earlyStopMonitors[id]?.stop
        updateTrainingState(for: id) {
            $0.status = .completed
            guard var stop, $0.currentTimestep < trainingConfig(for: id).totalTimesteps else { return }
            stop.step = $0.currentTimestep
            $0.earlyStop = stop
        }
    }
}
