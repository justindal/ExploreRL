import SwiftUI

private struct PreviewHUDStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.caption.monospacedDigit().weight(.semibold))
            .foregroundStyle(.white)
            .padding(8)
            .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 8))
            .padding(8)
            .accessibilityHidden(true)
    }
}

extension View {
    func previewHUDStyle() -> some View {
        modifier(PreviewHUDStyle())
    }
}
