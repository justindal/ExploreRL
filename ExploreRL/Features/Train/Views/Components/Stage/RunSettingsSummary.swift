import SwiftUI

struct RunSettingsSummary: View {
    let config: TrainingConfig
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Run settings")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Spacer()
                Button("Edit", action: onEdit)
                    .buttonStyle(.plain)
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.brand)
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            ForEach(rows, id: \.title) { row in
                LabeledContent {
                    Text(row.value)
                        .fontWeight(.medium)
                        .foregroundStyle(AppColor.ink)
                        .monospacedDigit()
                } label: {
                    Text(row.title)
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .font(.app(.subheadline))
                .padding(.vertical, 10)
                if row.title != rows.last?.title { Divider() }
            }
            .labeledContentStyle(AdaptiveLabeledContentStyle())
        }
    }

    private var rows: [(title: String, value: String)] {
        let learningRate: Double
        let batchSize: Int?
        switch config.algorithm {
        case .qLearning, .sarsa: (learningRate, batchSize) = (config.tabular.learningRate, nil)
        case .dqn: (learningRate, batchSize) = (Double(config.dqn.learningRate), config.dqn.batchSize)
        case .ppo: (learningRate, batchSize) = (Double(config.ppo.learningRate), config.ppo.batchSize)
        case .sac: (learningRate, batchSize) = (Double(config.sac.learningRate), config.sac.batchSize)
        case .td3: (learningRate, batchSize) = (Double(config.td3.learningRate), config.td3.batchSize)
        }
        var rows = [
            ("Training steps", config.totalTimesteps.formatted()),
            ("Learning rate", learningRate.formatted(.number.precision(.significantDigits(1...2)))),
        ]
        if let batchSize { rows.append(("Batch size", batchSize.formatted())) }
        rows.append(("Show the environment", config.renderDuringTraining ? "On" : "Off"))
        return rows
    }
}
