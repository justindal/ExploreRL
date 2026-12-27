import SwiftUI

struct ComparisonDetails: View {
    let viewModel: AgentComparisonViewModel

    var body: some View {
        let settings = viewModel.settings
        ComparisonTable(
            title: "Results",
            groups: [ComparisonGroup(title: "Results", rows: viewModel.results.rows)],
            names: viewModel.names)
        if settings.isIdentical {
            VStack(alignment: .leading, spacing: 4) {
                Text("Settings")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Both agents use the same settings.")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
        if !settings.groups.isEmpty {
            ComparisonTable(
                title: "Settings", detail: "Only what differs", groups: settings.groups,
                names: viewModel.names)
        }
        if let ownTopics = settings.ownTopics {
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                OwnSettingsList(
                    slot: slot, title: "Settings of \(viewModel.names[slot])",
                    topics: ownTopics[slot])
            }
        }
    }
}
