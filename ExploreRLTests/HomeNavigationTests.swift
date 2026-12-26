import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
@MainActor
struct HomeNavigationTests {
    @Test
    func testOpenRun_whenNothingIsOpen_pushesTheRun() {
        var navigation = HomeNavigation()
        navigation.openRun("CartPole", from: .suggestion)
        #expect(navigation.path.count == 1)
        #expect(navigation.run == HomeRun(environmentID: "CartPole", source: .suggestion))
    }

    @Test
    func testOpenRun_whenAnotherRunIsOpen_replacesIt() {
        var navigation = HomeNavigation()
        navigation.path.append(HomeRoute.explore)
        navigation.openRun("CartPole", from: .suggestion)
        navigation.openRun("Taxi", from: .hero)
        #expect(navigation.path.count == 2)
        #expect(navigation.run?.environmentID == "Taxi")
    }

    @Test
    func testPath_whenTheRunIsPopped_clearsTheRun() {
        var navigation = HomeNavigation()
        navigation.path.append(HomeRoute.explore)
        navigation.openRun("CartPole", from: .hero)
        navigation.path.removeLast()
        #expect(navigation.path.count == 1)
        #expect(navigation.run == nil)
    }

    @Test
    func testCloseRun_whenNoRunIsOpen_keepsThePath() {
        var navigation = HomeNavigation()
        navigation.path.append(HomeRoute.settings)
        navigation.closeRun()
        #expect(navigation.path.count == 1)
    }

    @Test
    func testReturnSource_whenTheRunIsTheCurrentOne_isTheHero() {
        let run = HomeRun(environmentID: "Taxi", source: .closeAgent)
        #expect(run.returnSource(currentRunID: nil) == .closeAgent)
        #expect(run.returnSource(currentRunID: "CartPole") == .closeAgent)
        #expect(run.returnSource(currentRunID: "Taxi") == .hero)
    }

    @Test
    func testOpenSession_whenTheAgentCannotLoad_reportsTheErrorAndStopsOpening() async {
        let vm = TrainViewModel()
        let session = SavedSession(
            id: UUID(), name: "Unavailable agent", environmentID: "MissingEnvironment",
            algorithmType: .dqn, trainingConfig: TrainingConfig(),
            trainingState: TrainingState(), envSettings: [:], savedAt: Date()
        )
        let task = vm.openSession(session)
        #expect(vm.openingSessions["MissingEnvironment"] != nil)
        #expect(vm.openSession(session) == nil)
        await task?.value
        #expect(vm.openingSessions.isEmpty)
        #expect(vm.sessionErrors["MissingEnvironment"] != nil)
        #expect(vm.env(for: "MissingEnvironment") == nil)
    }

    @Test
    func testLoadEnv_whileAnAgentIsOpening_waitsForTheAgent() async {
        let vm = TrainViewModel()
        vm.openingSessions["CartPole"] = SavedSession(
            id: UUID(), name: "Agent", environmentID: "CartPole",
            algorithmType: .dqn, trainingConfig: TrainingConfig(),
            trainingState: TrainingState(), envSettings: [:], savedAt: Date()
        )
        await vm.loadEnv(id: "CartPole")
        #expect(vm.env(for: "CartPole") == nil)
        vm.openingSessions = [:]
        await vm.loadEnv(id: "CartPole")
        #expect(vm.env(for: "CartPole") != nil)
    }
}
