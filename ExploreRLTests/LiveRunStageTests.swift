import Testing
@testable import ExploreRL

@MainActor
struct LiveRunStageTests {
    @Test
    func testInit_whenRunIsActive_showsTheStage() throws {
        let viewModel = TrainViewModel()
        for status in [TrainingStatus.training, .paused] {
            viewModel.updateTrainingState(for: "CartPole") { $0.status = status }
            let stage = try #require(LiveRunStage(id: "CartPole", vm: viewModel))
            #expect(stage.isTraining == (status == .training))
        }
    }

    @Test
    func testInit_whenThereIsNothingToShow_returnsNil() {
        let viewModel = TrainViewModel()
        #expect(LiveRunStage(id: nil, vm: viewModel) == nil)
        for status in [TrainingStatus.idle, .completed, .failed("Stopped")] {
            viewModel.updateTrainingState(for: "CartPole") { $0.status = status }
            #expect(LiveRunStage(id: "CartPole", vm: viewModel) == nil)
        }
    }

    @Test
    func testInit_whenRunHasEnded_keepsTheLastFrame() throws {
        let viewModel = TrainViewModel()
        viewModel.renderSnapshots["CartPole"] = 1
        for status in [TrainingStatus.completed, .failed("Stopped")] {
            viewModel.updateTrainingState(for: "CartPole") { $0.status = status }
            let stage = try #require(LiveRunStage(id: "CartPole", vm: viewModel))
            #expect(stage.showsEnvironment)
            #expect(!stage.isTraining)
        }
    }

    @Test
    func testInit_whenRunHasEndedWithoutAFrame_showsOnlyTheChart() throws {
        let viewModel = TrainViewModel()
        viewModel.updateTrainingState(for: "CartPole") {
            $0.status = .completed
            $0.rewardHistory = [1, 2]
        }
        let stage = try #require(LiveRunStage(id: "CartPole", vm: viewModel))
        #expect(!stage.showsEnvironment)
    }

    @Test
    func testInit_whenRenderingIsOff_showsOnlyTheChart() throws {
        let viewModel = TrainViewModel()
        viewModel.updateTrainingState(for: "CartPole") { $0.status = .training }
        for isRendering in [true, false] {
            viewModel.updateTrainingConfig(for: "CartPole") { $0.renderDuringTraining = isRendering }
            let stage = try #require(LiveRunStage(id: "CartPole", vm: viewModel))
            #expect(stage.showsEnvironment == isRendering)
        }
    }
}
