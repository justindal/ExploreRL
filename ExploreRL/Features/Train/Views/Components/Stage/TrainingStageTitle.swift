import SwiftUI

struct TrainingStageTitle: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let color: Color
    let signal: Color
    var title: String?
    var activity: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title ?? vm.runName(for: id))
                .font(.app(.largeTitle).bold())
            HStack(spacing: 8) {
                if vm.trainingState(for: id).status == .training {
                    Circle()
                        .fill(signal)
                        .frame(width: 8, height: 8)
                }
                Text(activity ?? vm.runActivity(for: id))
                    .font(.app(.subheadline).weight(.medium))
                    .monospacedDigit()
                    .opacity(0.85)
            }
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
    }
}
