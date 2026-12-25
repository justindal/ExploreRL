import Gymnazo
import Testing

@testable import ExploreRL

@MainActor
struct RewardCurveTests {
    @Test func averageMatchesTheTrailingWindow() {
        let curve = RewardCurve(steps: [1, 2, 3, 4], rewards: [0, 2, 4, 6], window: 2)
        #expect(curve.average.map(\.value) == [0, 1, 3, 5])
        #expect(curve.average(near: 3)?.value == 3)
    }

    @Test func longRunsKeepTheLatestEpisodeAndStayBounded() {
        let steps = Array(1...20_001)
        let curve = RewardCurve(steps: steps, rewards: steps.map(Double.init))
        #expect(curve.average.count <= 121)
        #expect(curve.average.last?.step == 20_001)
    }

    @Test func changeComparesTheAverageWithAnEarlierStep() {
        let curve = RewardCurve(steps: [1_000, 2_000, 3_000], rewards: [1, 5, 9], window: 1)
        #expect(curve.change == .init(amount: 4, steps: 1_000))
        #expect(RewardCurve(steps: [10], rewards: [1]).change == nil)
    }

    @Test func distantGoalsDoNotFlattenTheCurve() {
        let curve = RewardCurve(steps: [1, 2, 3], rewards: [10, 20, 30])
        #expect(curve.isWithinReach(45))
        #expect(!curve.isWithinReach(475))
    }

    @Test func everyEnvironmentHasAPosterAndAppearsOnce() async {
        let specs = await Gymnazo.registry().values.sorted { $0.id < $1.id }
        let visible = specs.withoutVersionAliases
        #expect(Set(visible.map(\.title)).count == visible.count)
        for spec in visible {
            #expect(EnvironmentPoster(environmentID: spec.id) != .generic, "\(spec.id)")
        }
    }
}
