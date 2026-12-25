import SwiftUI

struct HomeRunRow: View {
    let id: String
    let title: String
    @Bindable var vm: TrainViewModel
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: id))
                        .frame(width: 76, height: 76)
                        .clipShape(.rect(cornerRadius: 18, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.app(.headline))
                            .foregroundStyle(AppColor.ink)
                        Text(vm.runHeadline(for: id))
                            .font(.app(.subheadline))
                            .foregroundStyle(AppColor.secondaryInk)
                            .monospacedDigit()
                        ProgressView(value: progress)
                            .tint(AppColor.brand)
                            .accessibilityLabel("Training progress")
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens this training run")

            RunControlButton(id: id, vm: vm, ringColor: nil)
        }
    }

    private var progress: Double {
        min(
            1,
            vm.trainingState(for: id)
                .progress(totalTimesteps: vm.trainingConfig(for: id).totalTimesteps))
    }
}
