import SwiftUI

struct EvaluationSummaryCard: View {
    let state: EvaluationState
    let trainingReward: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.status.summaryTitle)
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                Text(formatted(state.meanReward))
                    .font(.system(size: 60, weight: .bold))
                    .foregroundStyle(AppColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                Text(comparison)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .monospacedDigit()
            .accessibilityElement(children: .combine)

            FactGrid {
                FactView("Best", state.episodeRewards.max(), digits: 1)
                FactView("Spread", state.stdReward.map { "± \(formatted($0))" } ?? "—")
                FactView("Episode length", state.meanLength, digits: 0)
            }
        }
        .surfacePanel()
    }

    private var comparison: String {
        guard let trainingReward else { return "Average reward" }
        return "Average reward, \(formatted(trainingReward)) in training"
    }

    private func formatted(_ value: Double?) -> String {
        value?.formatted(.number.precision(.fractionLength(1))) ?? "—"
    }
}
