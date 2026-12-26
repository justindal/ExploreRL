import SwiftUI

struct TrainingDetailBar: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let onOpenRun: (String) -> Void

    var body: some View {
        if let runID = vm.otherRunID(whileViewing: id) {
            CurrentRunBar(id: runID, vm: vm) { onOpenRun(runID) }
        } else if !vm.isFinished(id) {
            FloatingTrainingBar(
                id: id, vm: vm, trainingConfig: vm.trainingConfig(for: id),
                trainingState: vm.trainingState(for: id)
            )
        }
    }
}
