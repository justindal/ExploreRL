import SwiftUI

extension EnvironmentValues {
    @Entry var isStagePreview = false
    @Entry var showsPreviewHUD = true
}

private struct EnvironmentPreviewClip: ViewModifier {
    @Environment(\.isStagePreview) private var isStagePreview

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: isStagePreview ? 0 : 20, style: .continuous)
        content
            .clipShape(shape)
            .outlined(in: shape, isVisible: !isStagePreview)
    }
}

extension View {
    func environmentPreviewClip() -> some View {
        modifier(EnvironmentPreviewClip())
    }
}
