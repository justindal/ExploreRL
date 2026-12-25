import SwiftUI

struct RunControlButton: View {
    let id: String
    @Bindable var vm: TrainViewModel
    var ringColor: Color? = AppColor.brand

    var body: some View {
        switch state.status {
        case .training:
            button("Pause", symbol: "pause.fill") { Task { await vm.pauseTraining(for: id) } }
        case .paused:
            button("Resume", symbol: "play.fill") { vm.startTraining(for: id) }
                .disabled(!vm.trainingPolicy(for: id).isAllowed)
        case .completed, .failed, .idle:
            button("Dismiss", symbol: "xmark") { vm.currentRunID = nil }
        }
    }

    private func button(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.app(.body).weight(.semibold))
            .foregroundStyle(.primary)
            .frame(width: 44, height: 44)
            .background {
                if let ringColor {
                    ProgressRing(
                        progress: progress, lineWidth: 3, color: ringColor,
                        isWorking: vm.isSettingUp(id))
                } else {
                    Circle().fill(.primary.opacity(0.08))
                }
            }
            .contentShape(Circle())
            .buttonStyle(.plain)
            .contentTransition(.symbolEffect(.replace))
    }

    private var state: TrainingState { vm.trainingState(for: id) }

    private var progress: Double {
        state.progress(totalTimesteps: vm.trainingConfig(for: id).totalTimesteps)
    }
}
