import SwiftUI

struct RunSettingsHeader: View {
    let viewModel: RunSettingsViewModel
    let showsTitle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if showsTitle {
                Text("Run settings")
                    .font(.app(.largeTitle).bold())
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(subtitle)
                .foregroundStyle(AppColor.secondaryInk)
                .monospacedDigit()
            if viewModel.isTraining {
                Label(
                    "Live view and speed can change now. Pause training to change the rest.",
                    systemImage: "pause.circle")
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.brand)
                    .padding(.top, 6)
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var subtitle: String {
        let title = viewModel.environmentTitle
        if viewModel.isTraining { return "\(title), training now" }
        guard viewModel.hasProgress else { return title }
        let steps = viewModel.trainedSteps.formatted()
        return viewModel.trainedSteps >= viewModel.config.totalTimesteps
            ? "\(title), trained for \(steps) steps" : "\(title), paused at \(steps) steps"
    }
}
