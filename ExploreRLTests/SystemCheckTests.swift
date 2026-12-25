import Foundation
import Testing

@testable import ExploreRL

struct SystemCheckTests {
    @Test func durationAddsStepsAndUpdates() {
        let speed = TrainingSpeed(measuredAt: .now, secondsPerStep: 0.001, secondsPerUpdate: 0.01)
        var config = TrainingConfig()
        config.totalTimesteps = 2_000
        config.dqn.learningStarts = 1_000
        config.dqn.trainFrequency = 4
        config.dqn.gradientSteps = 2
        #expect(config.dqnUpdateCount == 500)
        #expect(abs(speed.duration(of: config) - 7) < 1e-9)

        config.dqn.gradientStepsMode = .asCollectedSteps
        #expect(config.dqnUpdateCount == 1_000)

        config.renderFPS = 50
        #expect(abs(speed.durationWithRendering(of: config) - 52) < 1e-9)
    }

    @Test func onlyTheMeasuredEnvironmentIsNotAnEstimate() {
        let speed = TrainingSpeed(measuredAt: .now, secondsPerStep: 0.001, secondsPerUpdate: 0.001)
        let estimates = TrainingEstimate.all(from: speed)
        #expect(estimates.filter(\.isMeasured).map(\.environmentID) == ["CartPole"])
        #expect(estimates.first?.duration == speed.measuredDuration)
        #expect(estimates.allSatisfy { $0.duration > 0 })
    }

    @Test(arguments: [
        (0.5, SpeedComparison.Trend.faster), (0.98, .same), (1.03, .same), (2, .slower),
    ])
    func comparisonFollowsTheChange(factor: Double, trend: SpeedComparison.Trend) {
        let previous = TrainingSpeed(
            measuredAt: .now, secondsPerStep: 0.002, secondsPerUpdate: 0.002)
        let current = TrainingSpeed(
            measuredAt: .now, secondsPerStep: 0.002 * factor, secondsPerUpdate: 0.002 * factor)
        #expect(SpeedComparison(current: current, previous: previous).trend == trend)
    }

    @Test func historyKeepsTheLastTwoChecks() throws {
        let name = "SystemCheckTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        var history = TrainingSpeedHistory.load(from: defaults)
        #expect(history.latest == nil)
        #expect(history.comparison == nil)
        for cost in [0.1, 0.2, 0.4] {
            history.record(
                TrainingSpeed(measuredAt: .now, secondsPerStep: cost, secondsPerUpdate: cost))
        }
        history.save(to: defaults)

        let restored = TrainingSpeedHistory.load(from: defaults)
        #expect(restored.latest?.secondsPerStep == 0.4)
        #expect(restored.previous?.secondsPerStep == 0.2)
        #expect(restored.comparison?.trend == .slower)
    }

    @Test func slowdownsAppearOnlyWhenTheyMatter() {
        var info = DeviceInfo()
        info.thermalState = "Nominal"
        info.availableMemoryBytes = 3_000_000_000
        #expect(Slowdown.current(info: info, device: .phone).isEmpty)

        info.lowPowerMode = true
        info.thermalState = "Serious"
        info.availableMemoryBytes = 100_000_000
        #expect(Slowdown.current(info: info, device: .phone).count == 3)
    }

    @Test(arguments: [(20.0, "under 1 min"), (89, "1 min"), (240, "4 mins"), (4_500, "1 hr, 15 mins")])
    func durationsAreRounded(seconds: Double, text: String) {
        #expect(seconds.roughDuration == text)
    }

    @Test @MainActor func checkSavesItsResultAndSkipsWhileTraining() async throws {
        let name = "SystemCheckTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let speed = TrainingSpeed(measuredAt: .now, secondsPerStep: 1, secondsPerUpdate: 1)
        let blocked = SystemCheckViewModel(defaults: defaults, trainingIsActive: { true }) { speed }
        blocked.start()
        #expect(!blocked.isRunning)

        let check = SystemCheckViewModel(defaults: defaults, trainingIsActive: { false }) { speed }

        check.start()
        #expect(check.isRunning)
        await check.waitUntilFinished()
        #expect(!check.isRunning)
        #expect(check.speed == speed)
        #expect(TrainingSpeedHistory.load(from: defaults).latest == speed)
    }

    @Test @MainActor func cancelledCheckKeepsTheLastResult() async throws {
        let name = "SystemCheckTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let check = SystemCheckViewModel(defaults: defaults, trainingIsActive: { false }) {
            try await Task.sleep(for: .seconds(60))
            return TrainingSpeed(measuredAt: .now, secondsPerStep: 1, secondsPerUpdate: 1)
        }
        check.start()
        check.cancel()
        await check.waitUntilFinished()
        #expect(!check.isRunning)
        #expect(check.speed == nil)
        #expect(check.errorMessage == nil)
    }
}

@Suite(.serialized)
struct TrainingSpeedTestTests {
    @Test @MainActor func measuresRealTraining() async throws {
        let speed = try await TrainingSpeedTest(targetSeconds: 1).run()
        #expect(speed.secondsPerStep > 0)
        #expect(speed.secondsPerUpdate > 0)
        #expect(speed.measuredDuration.isFinite)
    }

    @Test @MainActor func stopsWhenCancelled() async throws {
        let task = Task { try await TrainingSpeedTest(targetSeconds: 60).run() }
        try await Task.sleep(for: .milliseconds(500))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
