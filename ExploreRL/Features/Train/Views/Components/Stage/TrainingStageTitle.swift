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
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    status
                    badge
                }
                VStack(alignment: .leading, spacing: 8) {
                    status
                    badge
                }
            }
        }
        .foregroundStyle(color)
        .animation(.smooth, value: vm.isSolved(id))
        .accessibilityElement(children: .combine)
    }

    private var status: some View {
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

    @ViewBuilder
    private var badge: some View {
        if vm.isSolved(id) {
            SolvedBadge(color: color)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
        }
    }
}
