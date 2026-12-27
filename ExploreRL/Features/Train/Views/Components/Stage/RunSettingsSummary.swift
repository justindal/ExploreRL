import SwiftUI

struct RunSettingsSummary: View {
    let config: TrainingConfig
    let goal: Double?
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
        let batchSize: Int? = switch config.algorithm {
        case .qLearning, .sarsa: nil
        case .dqn: config.dqn.batchSize
        case .ppo: config.ppo.batchSize
        case .sac: config.sac.batchSize
        case .td3: config.td3.batchSize
        }
        var rows = [
            ("Training steps", config.totalTimesteps.formatted()),
            ("Learning rate", RunSettingTopic.learningRate.summary(for: config)),
        ]
        if let batchSize { rows.append(("Batch size", batchSize.formatted())) }
        if config.earlyStopping.isOn {
            rows.append(("Early stopping", config.earlyStopping.summary(environmentGoal: goal)))
        }
        rows.append(("Live view", config.renderDuringTraining ? "On" : "Off"))
        return rows
    }
}
