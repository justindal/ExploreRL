import SwiftUI

struct OnboardingBar: View {
    let back: (() -> Void)?
    let skip: (() -> Void)?

    static let height: CGFloat = 52

    var body: some View {
        HStack {
            if let back {
                Button("Back", systemImage: "chevron.backward", action: back)
                    .labelStyle(.iconOnly)
                    .keyboardShortcut(.cancelAction)
            }
            Spacer()
            if let skip {
                Button("Skip", action: skip)
            }
        }
        .buttonStyle(.onboardingLink)
        .padding(.horizontal, 10)
        .frame(height: Self.height)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

struct OnboardingLinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.subheadline).weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 0.85)
    }
}

extension ButtonStyle where Self == OnboardingLinkButtonStyle {
    static var onboardingLink: OnboardingLinkButtonStyle { .init() }
}
