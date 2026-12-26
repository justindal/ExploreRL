import SwiftUI

extension EnvironmentValues {
    @Entry var isStagePreview = false
    @Entry var showsPreviewHUD = true
}

private struct EnvironmentPreviewClip: ViewModifier {
    @Environment(\.isStagePreview) private var isStagePreview

    func body(content: Content) -> some View {
        content.clipShape(.rect(cornerRadius: isStagePreview ? 0 : 20, style: .continuous))
    }
}

extension View {
    func environmentPreviewClip() -> some View {
        modifier(EnvironmentPreviewClip())
    }
}
