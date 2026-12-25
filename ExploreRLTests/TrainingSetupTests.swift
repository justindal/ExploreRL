import Foundation
import Gymnazo
import Testing

@testable import ExploreRL

@MainActor
struct TrainingSetupTests {
    private let id = "CartPole"

    @Test func compilingReplacesTheTimeLeft() {
        let vm = trainingViewModel(phase: .compiling)
        #expect(vm.isCompiling(id))
        #expect(vm.isSettingUp(id))
        #expect(vm.runHeadline(for: id) == "Compiling…")
        #expect(vm.runDetail(for: id) == "Compiling…")
        #expect(vm.runActivity(for: id) == "Compiling the model")
    }

    @Test func preparingShowsStartingEvenWhenResumed() {
        let vm = trainingViewModel(phase: .preparing)
        #expect(!vm.isCompiling(id))
        #expect(vm.isSettingUp(id))
        #expect(vm.runHeadline(for: id) == "Starting…")
    }

    @Test func learningShowsTheTimeLeft() {
        for phase in [TrainingPhase.collecting, .updating] {
            let vm = trainingViewModel(phase: phase)
            #expect(!vm.isSettingUp(id))
            #expect(vm.runHeadline(for: id).hasSuffix("left"))
        }
    }

    @Test func pausingWhileCompilingShowsPaused() {
        let vm = trainingViewModel(phase: .compiling)
        vm.updateTrainingState(for: id) { $0.status = .paused }
        #expect(!vm.isSettingUp(id))
        #expect(vm.runHeadline(for: id) == "Paused")
    }

    private func trainingViewModel(phase: TrainingPhase) -> TrainViewModel {
        let vm = TrainViewModel()
        vm.updateTrainingState(for: id) {
            $0.status = .training
            $0.currentTimestep = 256
        }
        vm.trainingTimings[id] = TrainingTiming(startedAt: .now.addingTimeInterval(-10))
        vm.trainingPhases[id] = phase
        return vm
    }
}
