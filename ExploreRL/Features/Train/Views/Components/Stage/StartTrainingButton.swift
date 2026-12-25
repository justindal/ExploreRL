import SwiftUI

struct StartTrainingButton: View {
    let id: String
    @Bindable var vm: TrainViewModel

    var body: some View {
        let policy = vm.trainingPolicy(for: id)
        VStack(alignment: .leading, spacing: 8) {
            Button("Start Training", systemImage: "play.fill") { vm.startTraining(for: id) }
                .buttonStyle(.capsuleAction)
                .disabled(!policy.isAllowed)
            if let reason = policy.reason {
                Text(reason)
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
    }
}
