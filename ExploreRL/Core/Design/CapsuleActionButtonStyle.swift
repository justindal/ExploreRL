import SwiftUI

extension EnvironmentValues {
    @Entry var floatsCapsuleActions = false
}

struct CapsuleActionButtonStyle: ButtonStyle {
    var isProminent = true
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.floatsCapsuleActions) private var isFloating

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(.headline))
            .multilineTextAlignment(.center)
            .foregroundStyle(isProminent ? AppColor.paper : AppColor.ink)
            .frame(maxWidth: .infinity, minHeight: 34)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .modifier(CapsuleActionSurface(isProminent: isProminent))
            .contentShape(.capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .background {
                if isFloating && !isEnabled { Capsule().fill(AppColor.paper) }
            }
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

private struct CapsuleActionSurface: ViewModifier {
    let isProminent: Bool
    @Environment(\.floatsCapsuleActions) private var isFloating

    func body(content: Content) -> some View {
        if !isFloating {
            content.background(
                isProminent ? AppColor.prominentFill : AppColor.ink.opacity(0.08), in: .capsule)
        } else if #available(iOS 26, macOS 26, *) {
            content
                .background(
                    isProminent ? AppColor.prominentFill : AppColor.surface.opacity(0.7),
                    in: .capsule
                )
                .glassEffect(.regular, in: .capsule)
                .outlined(in: .capsule, isVisible: !isProminent)
        } else {
            content.background {
                Capsule()
                    .fill(isProminent ? AppColor.prominentFill : AppColor.surface)
                    .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
            }
            .outlined(in: .capsule, isVisible: !isProminent)
        }
    }
}

extension ButtonStyle where Self == CapsuleActionButtonStyle {
    static var capsuleAction: CapsuleActionButtonStyle { .init() }
    static var quietCapsuleAction: CapsuleActionButtonStyle { .init(isProminent: false) }
}
