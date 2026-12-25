import Foundation
import Gymnazo
import Synchronization

final class SpeedRecorder: Sendable {
    private struct Mark {
        var step: Int
        var seconds: Double
    }

    private struct Samples {
        var step = 0
        var collectionStart: Mark?
        var collectionEnd: Mark?
        var rounds: [Mark] = []
        var producedInvalidLoss = false
    }

    private let samples = Mutex(Samples())
    private let start = ContinuousClock.now
    private let warmUpSteps: Int
    private let targetSeconds: Double
    private let minimumRounds: Int

    nonisolated init(warmUpSteps: Int, targetSeconds: Double, minimumRounds: Int = 4) {
        self.warmUpSteps = warmUpSteps
        self.targetSeconds = targetSeconds
        self.minimumRounds = minimumRounds
    }

    nonisolated func recordStep(_ step: Int) {
        let mark = Mark(step: step, seconds: elapsed)
        samples.withLock {
            $0.step = step
            if step == warmUpSteps { $0.collectionStart = mark }
        }
    }

    nonisolated func recordPhase(_ phase: TrainingPhase) {
        let seconds = elapsed
        samples.withLock {
            let mark = Mark(step: $0.step, seconds: seconds)
            switch phase {
            case .compiling: $0.collectionEnd = mark
            case .updating: $0.rounds.append(mark)
            default: break
            }
        }
    }

    nonisolated func recordMetrics(_ metrics: [String: Double]) {
        guard let loss = metrics["loss"], !loss.isFinite else { return }
        samples.withLock { $0.producedInvalidLoss = true }
    }

    nonisolated var isFinished: Bool {
        let seconds = elapsed
        return samples.withLock {
            guard let first = $0.rounds.first else { return false }
            return $0.rounds.count > minimumRounds && seconds - first.seconds >= targetSeconds
        }
    }

    nonisolated func speed(updatesPerStep: Double, at date: Date) -> TrainingSpeed? {
        samples.withLock {
            guard !$0.producedInvalidLoss,
                let start = $0.collectionStart, let end = $0.collectionEnd,
                end.step > start.step,
                let first = $0.rounds.first, let last = $0.rounds.last,
                last.step > first.step, updatesPerStep > 0
            else { return nil }
            let perStep = (end.seconds - start.seconds) / Double(end.step - start.step)
            let steps = Double(last.step - first.step)
            let perTrainedStep = (last.seconds - first.seconds) / steps
            let secondsPerStep = min(perStep, perTrainedStep)
            return TrainingSpeed(
                measuredAt: date,
                secondsPerStep: secondsPerStep,
                secondsPerUpdate: (perTrainedStep - secondsPerStep) / updatesPerStep)
        }
    }

    private nonisolated var elapsed: Double {
        let duration = ContinuousClock.now - start
        return Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }
}
