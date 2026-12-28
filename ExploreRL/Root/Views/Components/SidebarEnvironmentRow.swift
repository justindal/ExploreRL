import SwiftUI

struct SidebarEnvironmentRow: View {
    let id: String
    let title: String
    let isSelected: Bool
    @Bindable var vm: TrainViewModel
    let action: () -> Void
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        Button(action: action) {
            HStack(spacing: usesPosters ? 12 : 10) {
                EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: id))
                    .frame(width: artSize, height: artSize)
                    .outlinedClip(in: .rect(cornerRadius: artSize * 0.25, style: .continuous))
                if usesPosters {
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        Text(detail)
                            .font(.app(.footnote))
                            .foregroundStyle(isTraining ? AppColor.brand : AppColor.secondaryInk)
                            .monospacedDigit()
                    }
                } else {
                    name
                    Spacer(minLength: 4)
                    if isActive {
                        Text(vm.runHeadline(for: id))
                            .font(.app(.footnote))
                            .foregroundStyle(isTraining ? AppColor.brand : AppColor.secondaryInk)
                            .monospacedDigit()
                    }
                }
            }
            .lineLimit(1)
        }
        .buttonStyle(SidebarRowButtonStyle(fill: isSelected ? AppColor.ink.opacity(0.09) : nil))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var name: some View {
        HStack(spacing: 5) {
            Text(title)
                .font(.app(.body).weight(isSelected ? .semibold : .regular))
                .foregroundStyle(AppColor.ink)
            if vm.hasSolution(for: id) {
                SolvedMark()
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.improving)
            }
        }
    }

    private var artSize: CGFloat { usesPosters ? 42 : 24 }

    private var detail: String {
        isActive ? vm.runHeadline(for: id) : vm.bestRewardSummary(for: id)
    }

    private var isTraining: Bool { vm.trainingState(for: id).status == .training }

    private var isActive: Bool {
        switch vm.trainingState(for: id).status {
        case .training, .paused: true
        case .idle, .completed, .failed: false
        }
    }
}
