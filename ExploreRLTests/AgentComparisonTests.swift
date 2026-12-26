import Foundation
import Testing

@testable import ExploreRL

@MainActor
struct AgentComparisonTests {
    private let fixture = SessionStorageFixture()
    private var storage: SessionStorage { fixture.storage }

    @Test func testCandidates_comeFromTheSameEnvironmentOnly() throws {
        let agent = try add("Mine")
        let match = try add("Other")
        let run = try add("Run", origin: .autosaved)
        var old = SessionStorageFixture.session(name: "Older version")
        old.environmentVersion = 0
        try fixture.addAgent(old)
        try add("Discrete lake", environment: "FrozenLake")
        try add("Big lake", environment: "FrozenLake8x8")
        let library = LibraryViewModel(storage: storage)
        library.loadSessions()

        let candidates = library.comparisonCandidates(for: agent)
        #expect(Set(candidates.saved.map(\.id)) == [match.id, old.id])
        #expect(candidates.recentRuns.map(\.id) == [run.id])

        let lake = try #require(library.sessions.first { $0.environmentID == "FrozenLake" })
        #expect(library.comparisonCandidates(for: lake).isEmpty)
        #expect(
            Set(library.comparisonCandidates(for: run).saved.map(\.id)) == [
                agent.id, match.id, old.id,
            ])
        #expect(library.comparisonCandidates(for: run).recentRuns.isEmpty)
    }

    @Test func testNames_staySeparateWhenAgentsShareOne() {
        let first = SessionStorageFixture.session(name: "Cart Pole")
        var second = SessionStorageFixture.session(name: "Pole")
        #expect(AgentPair(first, second).names == AgentPair("Cart Pole", "Pole"))

        second.name = "Cart Pole"
        #expect(AgentPair(first, second).names == AgentPair("Cart Pole (1)", "Cart Pole (2)"))
        second.results.currentTimestep = 60_000
        #expect(
            AgentPair(first, second).names
                == AgentPair("Cart Pole (\(first.stepsText))", "Cart Pole (\(second.stepsText))"))
        second.algorithmType = .ppo
        #expect(
            AgentPair(first, second).names == AgentPair("Cart Pole (DQN)", "Cart Pole (PPO)"))
    }

    @Test func testResults_showMissingValuesAsMissing() {
        var first = SessionStorageFixture.session()
        first.timingStartTimestep = 0
        var second = first
        second.results = TrainingResults()
        second.activeTrainingSeconds = nil
        let rows = ResultComparison(AgentPair(first, second)).rows
        #expect(rows.map(\.title) == ["Final reward", "Best reward", "Steps", "Training time"])
        #expect(rows.allSatisfy { !$0.values.first.isMissing })
        #expect(rows[1].values.first.text == 50.0.rewardText)
        #expect(rows[0].values.second == .missing("No episodes"))
        #expect(rows[1].values.second == .missing("No episodes"))
        #expect(rows[2].values.second == ComparisonValue(text: 0.formatted()))
        #expect(rows[3].values.second == .missing("Not recorded"))

        second.results.episodeCount = 4
        second.activeTrainingSeconds = 0
        let later = ResultComparison(AgentPair(first, second)).rows
        #expect(later[0].values.second == .missing("Not recorded"))
        #expect(later[3].values.second == .missing("Not recorded"))
    }

    @Test func testTrainingTime_saysWhenItCoversPartOfTheRun() {
        let partial = SessionStorageFixture.session()
        var whole = partial
        whole.timingStartTimestep = 0
        let time = ResultComparison(AgentPair(partial, whole)).rows[3].values
        #expect(time.first.text == "Over \(time.second.text)")
    }

    @Test func testCurves_ofUnequalLengthShareOneScale() async throws {
        let long = try add("Long")
        let short = try add("Short", episodes: 40)
        let vm = AgentComparisonViewModel(AgentPair(long, short), storage: storage)
        await vm.load()
        let curves = try #require(vm.curves)
        #expect(curves.first.points.last?.step == 6_000)
        #expect(curves.second.points.last?.step == 1_600)
        #expect(vm.notices.isEmpty)

        let scale = ComparisonScale(curves)
        #expect(scale.steps == 0...6_000)
        for point in curves.first.points + curves.second.points {
            #expect(scale.rewards.contains(point.value))
        }
        #expect(curves.first.point(near: 5_000) != nil)
        #expect(curves.second.point(near: 5_000) == nil)
        #expect(curves.second.point(near: 0) == nil)
        #expect(curves.second.point(near: 1_600) == curves.second.points.last)
    }

    @Test func testCurves_matchTheExistingSmoothing() async throws {
        let agent = try add("Agent")
        let curve = await storage.comparisonCurve(for: agent)
        let state = SessionStorageFixture.state
        #expect(
            curve.points
                == RewardCurve(steps: state.rewardStepHistory, rewards: state.rewardHistory).average
        )
        let last = try #require(curve.points.last?.value)
        #expect(abs(last - (state.meanReward ?? 0)) < 1e-9)
    }

    @Test func testDamagedCharts_useTheCopyInTheSummary() async throws {
        let whole = try add("Whole")
        let damaged = try add("Damaged")
        try Data("broken".utf8).write(to: storage.folder(for: damaged.id).history)
        let vm = AgentComparisonViewModel(AgentPair(whole, damaged), storage: storage)
        await vm.load()
        let curves = try #require(vm.curves)
        #expect(!curves.first.isDamaged && curves.second.isDamaged)
        #expect(curves.second.points == damaged.results.rewardPreview)
        #expect(!curves.second.points.isEmpty)
        #expect(vm.notices.count == 1 && vm.notices[0].contains("Damaged"))
    }

    @Test func testRunWithoutEpisodes_hasNoLine() async throws {
        let agent = try add("Agent")
        let empty = try add("Empty", episodes: 0)
        let vm = AgentComparisonViewModel(AgentPair(agent, empty), storage: storage)
        await vm.load()
        let curves = try #require(vm.curves)
        #expect(curves.second.points.isEmpty && !curves.second.isDamaged)
        #expect(ComparisonScale(curves).steps == 0...6_000)
        #expect(vm.notices == ["Empty hasn't finished an episode, so it has no line."])

        let nothing = ComparisonScale(AgentPair(curves.second, curves.second))
        #expect(nothing.steps == 0...1 && nothing.rewards == 0...1)
    }

    @Test func testLoad_readsEachHistoryOnce() async throws {
        let first = try add("First")
        let second = try add("Second")
        let vm = AgentComparisonViewModel(AgentPair(first, second), storage: storage)
        async let one: Void = vm.load()
        async let two: Void = vm.load()
        _ = await (one, two)
        let curves = vm.curves
        try FileManager.default.removeItem(at: storage.folder(for: first.id).history)
        await vm.load()
        #expect(vm.curves == curves && curves?.first.isDamaged == false)
    }

    @Test func testDifferentVersions_warnAboutTheRewards() throws {
        let first = SessionStorageFixture.session(name: "First")
        var second = SessionStorageFixture.session(name: "Second")
        #expect(
            AgentComparisonViewModel(AgentPair(first, second), storage: storage).notices.isEmpty)
        second.environmentVersion = 2
        #expect(
            AgentComparisonViewModel(AgentPair(first, second), storage: storage).notices.count == 1)
    }

    @discardableResult
    private func add(
        _ name: String, environment: String = "CartPole", origin: SessionOrigin = .saved,
        episodes: Int = 150
    ) throws -> SavedSession {
        var state = TrainingState()
        if episodes > 0 {
            for index in 1...episodes {
                state.recordEpisode(
                    reward: Double(index) / 3, length: index, timestep: index * 40)
            }
        }
        state.currentTimestep = episodes * 40
        var agent = SessionStorageFixture.session(name: name)
        agent.environmentID = environment
        agent.origin = origin
        agent.results = state.results
        let checkpoint = fixture.root.appending(path: UUID().uuidString)
        try fixture.addCheckpoint(to: checkpoint)
        try storage.save(agent, history: state.history, checkpoint: checkpoint)
        return agent
    }
}
