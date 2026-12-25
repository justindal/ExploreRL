import SwiftUI

struct CurrentRunBar: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(vm.runName(for: id))
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(vm.runHeadline(for: id))
                        .font(.app(.caption))
                        .foregroundStyle(AppColor.secondaryInk)
                        .monospacedDigit()
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens this training run")

            if vm.trainingState(for: id).currentTimestep > 0 {
                RunResetButton(id: id, vm: vm)
            }
            RunControlButton(id: id, vm: vm)
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .frame(maxWidth: 520)
        .trainingBarSurface()
    }
}
