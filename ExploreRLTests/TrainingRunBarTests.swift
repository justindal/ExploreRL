import Testing

@testable import ExploreRL

@MainActor
struct TrainingRunBarTests {
    @Test func untrainedEnvironmentShowsTheCurrentRun() {
        let vm = TrainViewModel()
        vm.currentRunID = "MetroRunner"
        #expect(vm.otherRunID(whileViewing: "CarRacing") == "MetroRunner")
        #expect(vm.otherRunID(whileViewing: "MetroRunner") == nil)
    }

    @Test func environmentWithItsOwnProgressKeepsItsOwnBar() {
        let vm = TrainViewModel()
        vm.currentRunID = "MetroRunner"
        vm.updateTrainingState(for: "CarRacing") { $0.status = .paused }
        #expect(vm.otherRunID(whileViewing: "CarRacing") == nil)
    }

    @Test func finishedRunHidesItsProgress() {
        let vm = TrainViewModel()
        vm.currentRunID = "CartPole"
        vm.updateTrainingConfig(for: "CartPole") { $0.totalTimesteps = 200 }
        vm.updateTrainingState(for: "CartPole") {
            $0.status = .training
            $0.currentTimestep = 100
        }
        #expect(vm.unfinishedRunID == "CartPole")
        #expect(vm.runProgress(for: "CartPole") == 0.5)
        vm.updateTrainingState(for: "CartPole") {
            $0.status = .completed
            $0.currentTimestep = 200
        }
        #expect(vm.unfinishedRunID == nil)
        #expect(vm.runProgress(for: "CartPole") == nil)
        #expect(vm.otherRunID(whileViewing: "Taxi") == nil)
        #expect(vm.currentRunID == "CartPole")
    }

    @Test func menuStaysTheSameWhileStepsAdvance() {
        let vm = TrainViewModel()
        vm.updateTrainingState(for: "CartPole") {
            $0.status = .training
            $0.currentTimestep = 100
        }
        let before = vm.menuAvailability(for: "CartPole")
        vm.updateTrainingState(for: "CartPole") { $0.currentTimestep = 200 }
        #expect(vm.menuAvailability(for: "CartPole") == before)
        #expect(!before.canLoad)
        #expect(before.canReset)
    }

    @Test func earlierChartPointsStayPutAsEpisodesArrive() {
        let steps = (1...3_000).map { $0 * 10 }
        let rewards = steps.map { Double($0 * 7_919 % 500) }
        let before = RewardCurve(steps: Array(steps.prefix(2_500)), rewards: Array(rewards.prefix(2_500)))
        let after = RewardCurve(steps: Array(steps.prefix(2_501)), rewards: Array(rewards.prefix(2_501)))
        #expect(after.average.dropLast() == before.average.dropLast())
        #expect(after.episodes == before.episodes)
        #expect(after.valueRange(including: nil) == before.valueRange(including: nil))
    }

    @Test func scaleCoversEveryValueAndHoldsStill() {
        #expect(ChartScale.values(covering: 12, 480) == ChartScale.values(covering: 11, 481))
        #expect(ChartScale.values(covering: 12, 480).contains(480))
        #expect(ChartScale.values(covering: 200, 200).contains(200))
        #expect(ChartScale.growingSteps(from: 0, to: 1_100) == ChartScale.growingSteps(from: 0, to: 1_150))
        #expect(ChartScale.growingSteps(from: 0, to: 1_150).contains(1_150))
    }

    @Test func movingScaleAlwaysContainsTheLatestPoint() {
        #expect(ChartScale.range(from: 0, to: 100, containing: [20, 80]) == 0...100)
        #expect(ChartScale.range(from: 0, to: 100, containing: [-10, 250]) == -10...250)
        #expect(ChartScale.range(from: 0, to: 100, containing: []) == 0...100)
    }

    @Test func singleEpisodeSitsInTheMiddleOfTheChart() {
        #expect(ChartScale.growingSteps(from: 500, to: 500) == 499...501)
    }

    @Test func trendAveragesAndLimitsPoints() {
        let trend = MetricTrend(values: (0..<1_000).map(Double.init), averages: true)
        #expect(trend.points.count == 32)
        #expect(trend.latest == 949.5)
        #expect(trend.heights.first == 0)
        #expect(trend.heights.last == 1)
        #expect(MetricTrend(values: [], averages: true).points.isEmpty)
        #expect(MetricTrend(values: [3], averages: false).latest == 3)
    }
}
