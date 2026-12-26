import SwiftUI

struct OnboardingView: View {
    let result: (FirstEnvironment) -> OnboardingResult
    let onFinish: (OnboardingResult) async -> Void

    @State private var step: OnboardingStep
    @State private var scene = EnvironmentPoster.cartPole
    @State private var practice = 0.0
    @State private var pick = FirstEnvironment.cartPole
    @State private var isLeaving = false
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.colorScheme) private var systemColorScheme

    init(
        step: OnboardingStep = .welcome,
        result: @escaping (FirstEnvironment) -> OnboardingResult,
        onFinish: @escaping (OnboardingResult) async -> Void
    ) {
        _step = State(initialValue: step)
        self.result = result
        self.onFinish = onFinish
    }

    var body: some View {
        GeometryReader { proxy in
            page
                .environment(
                    \.onboardingIsWide,
                    proxy.size.width >= 700 && proxy.size.width > proxy.size.height
                )
        }
        .overlay(alignment: .top) {
            OnboardingBar(
                back: step.previous.map { previous in { move(to: previous) } },
                skip: step == .choice ? nil : { finish(.home) }
            )
            .opacity(isLeaving ? 0 : 1)
        }
        .background { (poster?.background ?? AppColor.paper).ignoresSafeArea() }
        .foregroundStyle(poster?.ink ?? AppColor.ink)
        .environment(\.colorScheme, colorScheme)
        .disabled(isLeaving)
        #if os(iOS)
            .statusBarColorScheme(colorScheme)
        #endif
    }

    @ViewBuilder
    private var page: some View {
        switch step {
        case .welcome, .pitch:
            OnboardingWelcomePage(scene: $scene, isOpen: step == .pitch) {
                move(to: step.next ?? .learning)
            }
                .transition(.onboardingPage)
        case .learning:
            OnboardingLearningPage(practice: $practice) { move(to: .choice) }
                .transition(.onboardingPage)
        case .choice:
            OnboardingChoicePage(
                pick: $pick, isLeaving: isLeaving, result: result(pick), onFinish: finish
            )
            .transition(.onboardingPage)
        }
    }

    private var colorScheme: ColorScheme {
        guard let poster else { return systemColorScheme }
        return poster.usesDarkInk ? .light : .dark
    }

    private var poster: EnvironmentPoster? {
        switch step {
        case .welcome: nil
        case .pitch: scene
        case .learning: .cartPole
        case .choice: pick.poster
        }
    }

    private func move(to next: OnboardingStep) {
        let opensArtwork = step == .welcome || next == .welcome
        withAnimation(.smooth(duration: opensArtwork ? 0.75 : 0.45)) { step = next }
    }

    private func finish(_ result: OnboardingResult) {
        guard !isLeaving else { return }
        let settles = result.environmentID != nil && !reducesMotion
        withAnimation(.smooth(duration: 0.45)) { isLeaving = true }
        Task {
            if settles { try? await Task.sleep(for: .milliseconds(450)) }
            await onFinish(result)
        }
    }
}

extension AnyTransition {
    fileprivate static var onboardingPage: AnyTransition {
        .asymmetric(
            insertion: .opacity.animation(.smooth(duration: 0.3).delay(0.18)),
            removal: .opacity.animation(.smooth(duration: 0.18)))
    }
}

extension EnvironmentValues {
    @Entry var onboardingIsWide = false
}

#Preview("Welcome") {
    OnboardingView(result: { .train($0.id) }, onFinish: { _ in })
}

#Preview("Pitch") {
    OnboardingView(step: .pitch, result: { .train($0.id) }, onFinish: { _ in })
}

#Preview("How it learns") {
    OnboardingView(step: .learning, result: { .train($0.id) }, onFinish: { _ in })
}

#Preview("First agent") {
    OnboardingView(step: .choice, result: { .train($0.id) }, onFinish: { _ in })
}
