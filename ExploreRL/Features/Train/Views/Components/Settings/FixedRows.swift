import SwiftUI

struct FixedRows: View {
    let viewModel: RunSettingsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RunSettingsGroup(
                title: "Fixed for this run", icon: "lock.fill", fill: AppColor.ink.opacity(0.05)
            ) {
                SettingsRowLabel(
                    title: "Algorithm", value: viewModel.config.algorithm.rawValue, accessory: .none)
                ForEach(viewModel.fixedTopics) { topic in
                    row(topic.title, topic.summary(for: viewModel.config), sheet: .topic(topic))
                }
                if viewModel.hasEnvironmentSettings {
                    row("Environment", viewModel.environmentSummary, sheet: .wholeEnvironment)
                }
                row("Seed", viewModel.seedSummary, sheet: .seeds)
            }
            .foregroundStyle(AppColor.secondaryInk)
            Text("Changes above keep what the agent has learned and start a fresh optimizer.")
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .padding(.horizontal, 8)
        }
    }

    private func row(_ title: String, _ value: String, sheet: RunSettingsSheet) -> some View {
        Button { viewModel.sheet = sheet } label: {
            SettingsRowLabel(title: title, value: value)
        }
        .buttonStyle(.plain)
    }
}
