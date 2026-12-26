import SwiftUI

struct OnboardingWelcomePage: View {
    @Binding var scene: EnvironmentPoster
    let onContinue: () -> Void
    @Environment(\.onboardingIsWide) private var isWide
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static let scenes: [EnvironmentPoster] = [
        .cartPole, .lunarLander, .frozenLake, .metroRunner,
    ]

    var body: some View {
        OnboardingLayout {
            Color.clear
        } text: {
            OnboardingText(
                title: "Teach it to play.",
                detail: "Train AI agents that learn by trial and error, right on your device.",
                isLarge: true)
        } controls: {
            Button("Continue", action: onContinue)
                .buttonStyle(.capsuleAction)
                .keyboardShortcut(.defaultAction)
        }
        .background { artwork.ignoresSafeArea() }
        .task(id: reducesMotion) { await changeScenes() }
    }

    private var artwork: some View {
        GeometryReader { proxy in
            ZStack {
                EnvironmentPosterArt(
                    poster: scene, bottomInset: textHeight(in: proxy.size.height), fillsSky: true
                )
                .overlay {
                    if !isWide, scene != .cartPole || usesLargeText { textBackground }
                }
                .id(scene)
                .transition(.opacity)
            }
            .frame(width: proxy.size.width * (isWide ? 1.4 : 1), height: proxy.size.height)
            .frame(width: proxy.size.width, alignment: .leading)
            .clipped()
        }
    }

    private var usesLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    private func textHeight(in height: Double) -> Double {
        guard !isWide else { return 0 }
        return height * (usesLargeText ? 0.6 : 0.36)
    }

    private var textBackground: some View {
        LinearGradient(
            stops: [
                .init(color: scene.background.opacity(0), location: usesLargeText ? 0.4 : 0.56),
                .init(color: scene.background, location: usesLargeText ? 0.55 : 0.76),
            ],
            startPoint: .top, endPoint: .bottom)
    }

    private func changeScenes() async {
        while !reducesMotion {
            do { try await Task.sleep(for: .seconds(3.5)) } catch { return }
            let index = Self.scenes.firstIndex(of: scene) ?? 0
            withAnimation(.smooth(duration: 1.2)) {
                scene = Self.scenes[(index + 1) % Self.scenes.count]
            }
        }
    }
}
