import SwiftUI

struct EvaluationRunBar: View {
    let state: EvaluationState
    let isReady: Bool
    let onStart: () -> Void
    let onStop: () -> Void
    let onReload: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.app(.headline))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.app(.footnote))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: .leading)

            actionButton
        }
        .padding(.leading, 26)
        .padding(.trailing, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: 520)
        .trainingBarSurface()
    }

    private var actionButton: some View {
        Button(action.title, systemImage: action.symbol, action: action.perform)
            .labelStyle(.iconOnly)
            .font(.app(.title2))
            .foregroundStyle(.primary)
            .frame(width: 60, height: 60)
            .background { ProgressRing(progress: state.progress) }
            .contentShape(Circle())
            .buttonStyle(.plain)
            .contentTransition(.symbolEffect(.replace))
            .disabled(!isEnabled)
            .opacity(isEnabled ? 1 : 0.4)
    }

    private var action: (title: String, symbol: String, perform: () -> Void) {
        switch state.status {
        case .running: ("Stop Evaluation", "stop.fill", onStop)
        case .failed: ("Reload Agent", "arrow.clockwise", onReload)
        case .idle, .loading, .completed: ("Run Evaluation", "play.fill", onStart)
        }
    }

    private var isEnabled: Bool {
        switch state.status {
        case .running, .failed: true
        case .loading: false
        case .idle, .completed: isReady
        }
    }

    private var title: String {
        switch state.status {
        case .idle: "Ready to evaluate"
        case .loading: "Loading agent…"
        case .running:
            "Episode \(min(state.currentEpisode + 1, state.totalEpisodes)) of \(state.totalEpisodes)"
        case .completed: "Evaluation complete"
        case .failed: "Evaluation failed"
        }
    }

    private var detail: String {
        state.status == .running
            ? "Step \(state.currentStep.formatted())"
            : state.totalEpisodes == 1 ? "1 episode" : "\(state.totalEpisodes) episodes"
    }
}
