import SwiftUI

struct WelcomeGreeting<Action: View>: View {
    @ViewBuilder let action: Action
    @Environment(\.onboardingIsWide) private var isWide

    var body: some View {
        VStack(spacing: isWide ? 36 : 20) {
            FittingScrollView {
                VStack(spacing: 32) {
                    Color.clear
                        .frame(width: WelcomeIcon.size, height: WelcomeIcon.size)
                        .anchorPreference(key: WelcomeIconBoundsKey.self, value: .bounds) { $0 }
                        .accessibilityHidden(true)
                    OnboardingText(
                        title: "Welcome to ExploreRL",
                        detail: "Learn reinforcement learning by training agents yourself.",
                        alignment: .center)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .frame(maxHeight: isWide ? nil : .infinity)
            action
                .padding(.horizontal, 24)
                .frame(maxWidth: isWide ? 420 : 560)
        }
        .padding(.top, OnboardingBar.height)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct WelcomeIconBoundsKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
