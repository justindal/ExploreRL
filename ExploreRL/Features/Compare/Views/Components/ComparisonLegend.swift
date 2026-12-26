import SwiftUI

struct ComparisonLegend: View {
    let names: AgentPair<String>
    let curves: AgentPair<ComparisonCurve>?
    let selectedStep: Int?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        layout {
            ForEach(AgentSlot.allCases, id: \.self) { slot in
                VStack(alignment: .leading, spacing: 6) {
                    AgentLineKey(slot: slot)
                    Text(names[slot])
                        .font(.app(.subheadline).weight(.medium))
                        .foregroundStyle(AppColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(value(for: slot))
                        .font(.app(.title).bold())
                        .foregroundStyle(AppColor.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(names[slot]), \(slot.lineDescription.lowercased())")
                .accessibilityValue(value(for: slot))
            }
        }
    }

    private func value(for slot: AgentSlot) -> String {
        guard let curve = curves?[slot], let last = curve.points.last else { return "—" }
        guard let selectedStep else { return last.value.rewardText }
        if selectedStep > last.step { return "Ended" }
        return curve.point(near: selectedStep)?.value.rewardText ?? "—"
    }
}
