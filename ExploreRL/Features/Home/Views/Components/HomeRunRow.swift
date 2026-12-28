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
                        .outlinedClip(in: .rect(cornerRadius: 18, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(title)
                                .foregroundStyle(AppColor.ink)
                            if vm.isSolved(id) {
                                SolvedMark().foregroundStyle(AppColor.improving)
                            }
                        }
                        .font(.app(.headline))
                        Text(vm.runHeadline(for: id))
                            .font(.app(.subheadline))
                            .foregroundStyle(AppColor.secondaryInk)
                            .monospacedDigit()
                        if let progress = vm.runProgress(for: id) {
                            ProgressView(value: progress)
                                .tint(AppColor.brand)
                                .accessibilityLabel("Training progress")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens this training run")

            RunControlButton(id: id, vm: vm, ringColor: nil)
        }
    }
}
