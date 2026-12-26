import SwiftUI

struct PlayResultPanel: View {
    let result: PlayResult
    let agentName: String?
    var isBar = false
    let onRematch: () -> Void
    let onClose: () -> Void
    @State private var acceptsTaps = false

    var body: some View {
        Group {
            if isBar {
                HStack(spacing: 24) {
                    headline
                    Spacer(minLength: 0)
                    buttons.frame(width: 300)
                }
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    headline
                    if let agentScore = result.agentScore {
                        HStack(alignment: .top, spacing: 12) {
                            score("You", result.score, leads: result.score >= agentScore)
                            score(
                                agentName ?? "Agent", agentScore, leads: agentScore >= result.score)
                        }
                    }
                    buttons
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .animation(.smooth(duration: 0.25), value: result)
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            acceptsTaps = true
        }
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: isBar ? 1 : 4) {
            Text(result.title)
                .font(.app(isBar ? .title2 : .largeTitle).bold())
                .foregroundStyle(AppColor.ink)
            Text(result.detail)
                .font(.app(.subheadline))
                .foregroundStyle(AppColor.secondaryInk)
                .contentTransition(.numericText())
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button(
                result.agentScore == nil ? "Play Again" : "Rematch",
                systemImage: "arrow.counterclockwise", action: onRematch
            )
            .buttonStyle(.capsuleAction)
            .keyboardShortcut(.defaultAction)
            Button("Done", action: onClose)
                .buttonStyle(.quietCapsuleAction)
                .frame(maxWidth: 120)
        }
        .fixedSize(horizontal: false, vertical: true)
        .allowsHitTesting(acceptsTaps)
    }

    private func score(_ name: String, _ value: Int, leads: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.app(.footnote).weight(.medium))
                .foregroundStyle(AppColor.secondaryInk)
                .lineLimit(1)
            Text(value, format: .number)
                .font(.system(size: 40, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(leads ? AppColor.ink : AppColor.secondaryInk)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText(value: Double(value)))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
