import SwiftUI

struct SystemCheckResults: View {
    let check: SystemCheckViewModel
    var showsArtwork = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsHeading(title: "Training time")
            if let comparison = check.history.comparison {
                Label(comparison.text, systemImage: symbol(for: comparison.trend))
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(color(for: comparison.trend))
            }
            SettingsRowGroup {
                ForEach(check.estimates) { row(for: $0) }
            }
            if let note = check.renderingNote {
                Text(note)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
    }

    private func row(for estimate: TrainingEstimate) -> some View {
        HStack(spacing: 14) {
            if showsArtwork {
                EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: estimate.environmentID))
                    .frame(width: 48, height: 48)
                    .outlinedClip(in: .rect(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(estimate.title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(estimate.detail)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            Spacer(minLength: 8)
            Text(estimate.duration.roughDuration)
                .font(.app(.headline))
                .foregroundStyle(AppColor.ink)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    private func symbol(for trend: SpeedComparison.Trend) -> String {
        switch trend {
        case .faster: "arrow.up.right"
        case .same: "equal"
        case .slower: "arrow.down.right"
        }
    }

    private func color(for trend: SpeedComparison.Trend) -> Color {
        switch trend {
        case .faster: AppColor.improving
        case .same: AppColor.secondaryInk
        case .slower: AppColor.declining
        }
    }
}
