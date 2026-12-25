import SwiftUI

struct CapsuleActionButtonStyle: ButtonStyle {
    var isProminent = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.headline))
            .multilineTextAlignment(.center)
            .foregroundStyle(isProminent ? AppColor.paper : AppColor.ink)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(
                isProminent ? AppColor.prominentFill : AppColor.ink.opacity(0.08), in: .capsule
            )
            .contentShape(.capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == CapsuleActionButtonStyle {
    static var capsuleAction: CapsuleActionButtonStyle { .init() }
    static var quietCapsuleAction: CapsuleActionButtonStyle { .init(isProminent: false) }
}
