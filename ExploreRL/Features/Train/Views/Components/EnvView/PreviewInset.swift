import SwiftUI

extension EnvironmentValues {
    @Entry var previewInset: CGFloat = 0
}

private struct PreviewInset: ViewModifier {
    @Environment(\.previewInset) private var inset

    func body(content: Content) -> some View {
        if inset > 0 {
            content
                .padding(.horizontal, inset)
                .distortionEffect(
                    ShaderLibrary.extendSides(.boundingRect, .float(inset)),
                    maxSampleOffset: CGSize(width: inset + 3, height: 0))
        } else {
            content
        }
    }
}

extension View {
    func previewInset() -> some View {
        modifier(PreviewInset())
    }
}
