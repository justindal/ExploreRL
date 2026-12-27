import SwiftUI

struct OwnSettingsList: View {
    var slot: AgentSlot?
    let title: String
    let topics: [SettingsComparison.OwnTopic]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                if let slot { AgentLineKey(slot: slot) }
                Text(title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.bottom, 8)
            ForEach(topics) { topic in
                if topic.facts.count > 1 {
                    OwnTopicRow(topic: topic)
                } else {
                    SessionFactList(facts: [SessionFact(topic.title, topic.summary)])
                }
                if topic.id != topics.last?.id { Divider() }
            }
        }
    }
}

private struct OwnTopicRow: View {
    let topic: SettingsComparison.OwnTopic
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
            } label: {
                LabeledContent {
                    HStack(spacing: 8) {
                        Text(topic.summary)
                            .fontWeight(.medium)
                            .foregroundStyle(AppColor.ink)
                            .monospacedDigit()
                        Image(systemName: "chevron.down")
                            .imageScale(.small)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppColor.secondaryInk)
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    }
                } label: {
                    Text(topic.title)
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .font(.app(.subheadline))
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(isExpanded ? "Hides these settings" : "Shows all of these settings")
            if isExpanded {
                SessionFactList(facts: topic.facts)
                    .padding(.leading, 16)
            }
        }
    }
}
