import SwiftUI

struct SolvedAgentPanel: View {
    let agent: SavedSession

    var body: some View {
        HStack(spacing: 14) {
            SolvedMark()
                .font(.app(.title2))
                .foregroundStyle(AppColor.improving)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Solved by a saved agent")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(detail)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
            }
        }
        .surfacePanel(padding: 16, horizontalPadding: 18)
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        [agent.name, agent.results.meanReward.map { "\($0.rewardText) average" }]
            .compactMap(\.self)
            .joined(separator: ", ")
    }
}
