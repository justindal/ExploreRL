import SwiftUI

struct HomeContinueCard: View {
    let run: SavedSession
    let onContinue: () -> Void
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                EnvironmentPosterArt(poster: poster)
                    .frame(width: 48, height: 48)
                    .clipShape(.rect(cornerRadius: 13, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(poster.ink.opacity(0.22), lineWidth: 1)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(environmentTitles[run.environmentID] ?? run.environmentID)
                        .font(.app(.headline))
                    Text(run.stepsText)
                        .font(.app(.subheadline))
                        .opacity(0.8)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            ProgressView(value: run.trainingProgress)
                .tint(poster.signal)
                .accessibilityLabel("Training progress")
            Button(action: onContinue) {
                Text("Keep Training")
                    .font(.app(.headline))
                    .foregroundStyle(Color(hex: 0x10182F))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(.white, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(poster.ink)
        .padding(18)
        .background(poster.background, in: .rect(cornerRadius: 30, style: .continuous))
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: run.environmentID)
    }
}

struct HomeContinueRow: View {
    let run: SavedSession
    let onContinue: () -> Void
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: run.environmentID))
                .frame(width: 60, height: 60)
                .outlinedClip(in: .rect(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(run.stepsText)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
                ProgressView(value: run.trainingProgress)
                    .tint(AppColor.brand)
                    .accessibilityLabel("Training progress")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onContinue) {
                Text("Train")
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.paper)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(AppColor.brand, in: .capsule)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Keep training \(title)")
        }
    }

    private var title: String {
        environmentTitles[run.environmentID] ?? run.environmentID
    }
}

private extension SavedSession {
    var trainingProgress: Double {
        min(1, Double(results.currentTimestep) / Double(max(1, trainingConfig.totalTimesteps)))
    }
}
