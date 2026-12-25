import SwiftUI

extension EnvironmentValues {
    @Entry var previewTopBleed: CGFloat?
}

private struct EnvironmentPreviewClip: ViewModifier {
    @Environment(\.previewTopBleed) private var topBleed

    func body(content: Content) -> some View {
        content.mask {
            RoundedRectangle(cornerRadius: topBleed == nil ? 20 : 0, style: .continuous)
                .padding(.top, -(topBleed ?? 0))
        }
    }
}

private struct PreviewTopBleed: ViewModifier {
    @Environment(\.previewTopBleed) private var topBleed

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                LinearGradient(
                    colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom
                )
                .frame(height: topBleed ?? 0)
                .allowsHitTesting(false)
            }
            .padding(.top, -(topBleed ?? 0))
    }
}

extension View {
    func environmentPreviewClip() -> some View {
        modifier(EnvironmentPreviewClip())
    }

    func bleedsIntoStage() -> some View {
        modifier(PreviewTopBleed())
    }
}
