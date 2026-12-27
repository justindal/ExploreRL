import SwiftUI

struct ComparisonTable: View {
    let title: String
    var detail: String?
    let groups: [ComparisonGroup]
    let names: AgentPair<String>
    var showsLineKeys = true
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isStacked {
                heading
                    .padding(.bottom, 8)
            } else {
                header
            }
            ForEach(groups) { group in
                if group.id != groups.first?.id { Divider() }
                if group.needsTitle && groups.count > 1 {
                    Text(group.title)
                        .font(.app(.footnote).weight(.semibold))
                        .foregroundStyle(AppColor.ink)
                        .padding(.top, 14)
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(group.rows) { row in
                    if isStacked {
                        StackedComparisonRow(
                            row: row, names: names, showsLineKeys: showsLineKeys)
                    } else {
                        ComparisonTableRow(row: row, names: names)
                    }
                    if row.id != group.rows.last?.id { Divider() }
                }
            }
        }
    }

    private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.app(.headline))
                .foregroundStyle(AppColor.ink)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(detail)
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
            }
        }
    }

    private var header: some View {
        ComparisonColumns(alignment: .bottom) {
            heading
        } value: { slot in
            VStack(alignment: .trailing, spacing: 4) {
                if showsLineKeys { AgentLineKey(slot: slot) }
                Text(names[slot])
                    .font(.app(.caption))
                    .foregroundStyle(AppColor.secondaryInk)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
            .accessibilityHidden(true)
        }
        .padding(.bottom, 8)
    }
}

private struct ComparisonTableRow: View {
    let row: ComparisonRow
    let names: AgentPair<String>

    var body: some View {
        ComparisonColumns {
            Text(row.title)
                .foregroundStyle(AppColor.secondaryInk)
        } value: { slot in
            ComparisonValueText(value: row.values[slot])
                .multilineTextAlignment(.trailing)
        }
        .font(.app(.subheadline))
        .padding(.vertical, 12)
        .comparisonAccessibility(row, names: names)
    }
}

private struct StackedComparisonRow: View {
    let row: ComparisonRow
    let names: AgentPair<String>
    let showsLineKeys: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(row.title)
                .foregroundStyle(AppColor.secondaryInk)
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 10) {
                        if showsLineKeys { AgentLineKey(slot: slot) }
                        Text(names[slot])
                            .foregroundStyle(AppColor.secondaryInk)
                    }
                    .font(.app(.caption))
                    ComparisonValueText(value: row.values[slot])
                }
            }
        }
        .font(.app(.subheadline))
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .comparisonAccessibility(row, names: names)
    }
}

private struct ComparisonColumns<Title: View, Value: View>: View {
    var alignment = VerticalAlignment.firstTextBaseline
    @ViewBuilder let title: Title
    @ViewBuilder let value: (AgentSlot) -> Value

    var body: some View {
        HStack(alignment: alignment, spacing: 12) {
            title
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                value(slot)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }
}

private struct ComparisonValueText: View {
    let value: ComparisonValue

    var body: some View {
        Text(value.text)
            .fontWeight(value.isMissing ? .regular : .medium)
            .foregroundStyle(value.isMissing ? AppColor.secondaryInk : AppColor.ink)
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    fileprivate func comparisonAccessibility(
        _ row: ComparisonRow, names: AgentPair<String>
    ) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(row.title)
            .accessibilityValue(
                AgentSlot.allCases.map { "\(names[$0]): \(row.values[$0].text)" }
                    .joined(separator: ", "))
    }
}
