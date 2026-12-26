import SwiftUI

struct OnboardingWelcomePage: View {
    @Binding var scene: EnvironmentPoster
    let isOpen: Bool
    let onContinue: () -> Void
    @Environment(\.onboardingIsWide) private var isWide
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    private static let scenes: [EnvironmentPoster] = [
        .cartPole, .lunarLander, .frozenLake, .metroRunner,
    ]

    var body: some View {
        OnboardingLayout {
            Color.clear
        } text: {
            OnboardingText(
                title: "Teach it to play.",
                detail: "Agents learn by trial and error, right on your device.",
                isLarge: true
            )
            .modifier(WelcomeStage(isShown: isOpen))
        } controls: {
            continueButton(isActive: isOpen || !isWide)
                .modifier(WelcomeStage(isShown: isOpen || !isWide))
        }
        .overlay {
            WelcomeGreeting {
                if isWide {
                    continueButton(isActive: !isOpen)
                } else {
                    continueButton(isActive: false).hidden()
                }
            }
            .modifier(WelcomeStage(isShown: !isOpen))
        }
        .backgroundPreferenceValue(WelcomeIconBoundsKey.self) { bounds in
            GeometryReader { proxy in
                WelcomeArtwork(
                    scene: scene, isOpen: isOpen, iconFrame: bounds.map { proxy[$0] } ?? .zero)
            }
            .ignoresSafeArea()
        }
        .task(id: isOpen && !reducesMotion) { await changeScenes() }
    }

    private func continueButton(isActive: Bool) -> some View {
        Button("Continue", action: onContinue)
            .buttonStyle(.capsuleAction)
            .keyboardShortcut(isActive ? .defaultAction : nil)
    }

    private func changeScenes() async {
        while isOpen, !reducesMotion {
            do { try await Task.sleep(for: .seconds(3.5)) } catch { return }
            let index = Self.scenes.firstIndex(of: scene) ?? 0
            withAnimation(.smooth(duration: 1.2)) {
                scene = Self.scenes[(index + 1) % Self.scenes.count]
            }
        }
    }
}

private struct WelcomeStage: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .animation(isShown ? .smooth(duration: 0.35).delay(0.3) : .smooth(duration: 0.2)) {
                $0.opacity(isShown ? 1 : 0)
            }
            .allowsHitTesting(isShown)
            .accessibilityHidden(!isShown)
    }
}
