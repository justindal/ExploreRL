import SwiftUI

extension EnvironmentValues {
    @Entry var previewPinnedTop: CGFloat?
}

private struct EnvironmentPreviewClip: ViewModifier {
    @Environment(\.previewPinnedTop) private var pinnedTop

    func body(content: Content) -> some View {
        content.mask {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .padding(.top, hiddenHeight(in: proxy))
            }
        }
    }

    private func hiddenHeight(in proxy: GeometryProxy) -> CGFloat {
        guard let pinnedTop else { return 0 }
        let overlap = pinnedTop - proxy.frame(in: .scrollView(axis: .vertical)).minY
        return min(max(0, overlap), proxy.size.height)
    }
}

extension View {
    func environmentPreviewClip() -> some View {
        modifier(EnvironmentPreviewClip())
    }
}
