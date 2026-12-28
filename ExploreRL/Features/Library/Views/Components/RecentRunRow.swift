import SwiftUI

struct RecentRunRow: View {
    let run: SavedSession
    @Environment(\.environmentTitles) private var environmentTitles
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: run.environmentID))
                .frame(width: 44, height: 44)
                .outlinedClip(in: .rect(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
                layout {
                    Text(environmentTitles[run.environmentID] ?? run.environmentID)
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(AppColor.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(run.modifiedAt, format: .relative(presentation: .named))
                        .font(.app(.caption))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                Text("\(run.algorithmType.rawValue), \(run.stepsText)")
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

extension SavedSession {
    var isUnfinished: Bool {
        !results.hasFinished(totalTimesteps: trainingConfig.totalTimesteps)
    }

    var stepsText: String {
        let steps = results.currentTimestep.formatted()
        return isUnfinished
            ? "\(steps) of \(trainingConfig.totalTimesteps.formatted()) steps" : "\(steps) steps"
    }
}
