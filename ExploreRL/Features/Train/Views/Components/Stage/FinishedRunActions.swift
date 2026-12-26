import SwiftUI

struct FinishedRunActions: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let onEvaluate: () -> Void
    @State private var showsContinuation = false

    var body: some View {
        let policy = vm.trainingPolicy(for: id)
        VStack(alignment: .leading, spacing: 8) {
            SessionPrimaryActions(
                canTrain: policy.isAllowed, onLoad: { showsContinuation = true },
                onEvaluate: onEvaluate
            )
            .disabled(!vm.canSnapshot(id))
            if let notice = vm.autoSaveNotices[id] ?? vm.trainingState(for: id).statusMessage
                ?? policy.reason
            {
                Text(notice)
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        .sheet(isPresented: $showsContinuation) {
            ContinueTrainingSheet(id: id, vm: vm)
                .presentationDetents([.medium])
        }
    }
}
