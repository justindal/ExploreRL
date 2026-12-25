import Foundation

@Observable
final class SystemCheckViewModel {
    private(set) var history: TrainingSpeedHistory
    private(set) var isRunning = false
    private(set) var errorMessage: String?
    @ObservationIgnored private var task: Task<Void, Never>?
    private let defaults: UserDefaults
    private let trainingIsActive: () -> Bool
    private let measure: () async throws -> TrainingSpeed

    init(
        defaults: UserDefaults = .standard,
        trainingIsActive: @escaping () -> Bool = { TrainingActivity.shared.isTraining },
        measure: @escaping () async throws -> TrainingSpeed = { try await TrainingSpeedTest().run() }
    ) {
        self.defaults = defaults
        self.trainingIsActive = trainingIsActive
        self.measure = measure
        history = .load(from: defaults)
    }

    var speed: TrainingSpeed? { history.latest }

    var isTraining: Bool { trainingIsActive() }

    var estimates: [TrainingEstimate] {
        speed.map(TrainingEstimate.all) ?? []
    }

    var renderingNote: String? {
        guard let speed else { return nil }
        let config = EnvironmentDefaults.config(for: TrainingSpeed.measuredEnvironmentID)
        return "Cart Pole takes \(speed.durationWithRendering(of: config).roughDuration) or more while Render During Training is on, because it shows \(config.renderFPS) steps a second. Turn it off in training settings to train at full speed."
    }

    func start() {
        guard !isRunning, !isTraining else { return }
        isRunning = true
        errorMessage = nil
        task = Task {
            defer {
                isRunning = false
                task = nil
            }
            do {
                history.record(try await measure())
                history.save(to: defaults)
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func cancel() {
        task?.cancel()
    }

    func waitUntilFinished() async {
        await task?.value
    }
}
