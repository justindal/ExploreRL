import Foundation
import Testing

@testable import ExploreRL

@Suite(.serialized)
struct WorkspaceNavigationTests {
    @Test
    @MainActor
    func ipadSidebarSelectionKeepsTheCompactTrainingDestination() {
        var navigation = TrainNavigation()
        navigation.selectedEnvironmentID = "MetroRunner-v0"
        let destination = WorkspaceDestination(tab: .train, environmentID: navigation.selectedEnvironmentID)
        #expect(destination == .environment("MetroRunner-v0"))
        #expect(destination.tab == .train)
        #expect(navigation.path == ["MetroRunner-v0"])
        #expect(WorkspaceDestination(tab: .library, environmentID: navigation.selectedEnvironmentID) == .tab(.library))
        #expect(WorkspaceDestination(tab: .train, environmentID: nil) == .tab(.train))
        #expect(AppTab(rawValue: "Train") == .train)
        #expect(AppTab(rawValue: "Home") == .home)
        #expect(WorkspaceDestination(tab: .home, environmentID: navigation.selectedEnvironmentID) == .tab(.home))
    }

    @Test
    @MainActor
    func invalidSettingDraftBlocksOnlyItsEnvironment() {
        let vm = TrainViewModel()
        vm.invalidSettingsEnvs.insert("MetroRunner-v0")
        vm.startTraining(for: "MetroRunner-v0")
        #expect(!vm.trainingPolicy(for: "MetroRunner-v0").isAllowed)
        #expect(vm.trainingTasks.isEmpty)
        #expect(vm.trainingPolicy(for: "CartPole").isAllowed)
        vm.invalidSettingsEnvs.remove("MetroRunner-v0")
        #expect(vm.trainingPolicy(for: "MetroRunner-v0").isAllowed)
    }

    @Test
    @MainActor
    func cancelledAgentLoadDoesNotLeaveTheScreenLoading() async {
        let vm = EvaluateViewModel()
        let session = SavedSession(
            id: UUID(), name: "Unavailable agent", environmentID: "MissingEnvironment",
            algorithmType: .dqn, trainingConfig: TrainingConfig(),
            results: TrainingResults(), envSettings: [:], savedAt: Date()
        )
        let task = Task { await vm.loadSession(session) }
        task.cancel()
        await task.value
        #expect(vm.state.status == .idle)
        #expect(vm.env == nil)
    }

    @Test
    @MainActor
    func failedAgentLoadCanBeRetriedWithoutShowingAReadyEnvironment() async {
        let vm = EvaluateViewModel()
        let session = SavedSession(
            id: UUID(), name: "Unavailable agent", environmentID: "MissingEnvironment",
            algorithmType: .dqn, trainingConfig: TrainingConfig(),
            results: TrainingResults(), envSettings: [:], savedAt: Date()
        )
        for _ in 0..<2 {
            await vm.loadSession(session)
            #expect(vm.state.status.errorMessage != nil)
            #expect(vm.env == nil)
        }
    }

    @Test
    @MainActor
    func trainingSelectionSurvivesCompactAndSplitNavigation() {
        var navigation = TrainNavigation()
        navigation.path = ["MetroRunner-v0"]
        #expect(navigation.selectedEnvironmentID == "MetroRunner-v0")
        navigation.selectedEnvironmentID = "CartPole"
        #expect(navigation.path == ["CartPole"])
        navigation.path.removeAll()
        #expect(navigation.selectedEnvironmentID == nil)
    }

    @Test
    @MainActor
    func partialEvaluationDoesNotReportSuccess() {
        var state = EvaluationState()
        #expect(!state.showsResults)
        state.status = .running
        #expect(state.showsResults)
        state.recordEpisode(reward: 12, length: 30)
        #expect(state.averageTitle == "Average so far")
        #expect(state.progress == 0.1)

        state.status = .failed("Checkpoint unavailable")
        #expect(state.averageTitle == "Reward of 1 episode")
        #expect(state.status.errorMessage == "Checkpoint unavailable")
        #expect(state.progress == 0)

        state.status = .idle
        state.recordEpisode(reward: 20, length: 31)
        #expect(state.averageTitle == "Average of 2 episodes")
        state.status = .completed
        #expect(state.averageTitle == "Average reward")
        #expect(state.status.errorMessage == nil)
        #expect(state.showsResults)
    }

    @Test
    @MainActor
    func changingTheNextEvaluationKeepsAFinishedOneComplete() {
        var state = EvaluationState()
        state.totalEpisodes = 1
        state.recordEpisode(reward: 5, length: 9)
        state.status = .completed
        state.totalEpisodes = 50
        #expect(state.progress == 1)
        #expect(state.episodes == [EvaluationEpisode(number: 1, reward: 5, length: 9)])
    }

    @Test
    @MainActor
    func bestEpisodeNeedsAClearLead() {
        var state = EvaluationState()
        state.recordEpisode(reward: 500, length: 500)
        #expect(state.bestEpisode == nil)
        state.recordEpisode(reward: 210, length: 210)
        #expect(state.bestEpisode?.number == 1)
        state.recordEpisode(reward: 500, length: 500)
        #expect(state.bestEpisode == nil)
    }
}
