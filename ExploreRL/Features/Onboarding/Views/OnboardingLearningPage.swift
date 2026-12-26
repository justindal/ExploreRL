import SwiftUI

struct OnboardingLearningPage: View {
    @Binding var practice: Double
    let onContinue: () -> Void
    @State private var hasTakenOver = false
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        OnboardingLayout {
            StageBanner(poster: .cartPole) {
                PracticeCartPole(practice: practice)
            }
            .aspectRatio(1.35, contentMode: .fit)
        } text: {
            VStack(alignment: .leading, spacing: 22) {
                OnboardingText(
                    title: practice > 0.85 ? "Then it gets good." : "It starts out terrible.",
                    detail: "Every try earns a reward. Drag to see what practice does.")
                PracticeSlider(practice: $practice) { hasTakenOver = true }
            }
        } controls: {
            Button("Continue", action: onContinue)
                .buttonStyle(.capsuleAction)
                .keyboardShortcut(.defaultAction)
        }
        .animation(.smooth, value: practice > 0.85)
        .task { await playOnce() }
    }

    private func playOnce() async {
        guard !reducesMotion, practice == 0 else { return }
        do {
            try await Task.sleep(for: .seconds(2.5))
            while !hasTakenOver, practice < 1 {
                practice = min(1, practice + 1.0 / 300)
                try await Task.sleep(for: .milliseconds(16))
            }
        } catch {}
    }
}
