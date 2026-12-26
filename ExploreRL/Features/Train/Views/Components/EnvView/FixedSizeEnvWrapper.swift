import SwiftUI

extension EnvironmentValues {
    @Entry var previewMaximumHeight: CGFloat = 480
    @Entry var previewMaximumScale: CGFloat = 1
}

struct EnvPreviewFrame<Content: View>: View {
    let baseSize: CGSize
    @ViewBuilder let content: Content
    @Environment(\.previewMaximumHeight) private var maximumHeight
    @Environment(\.previewMaximumScale) private var maximumScale

    var body: some View {
        Color.clear
            .aspectRatio(baseSize.width / baseSize.height, contentMode: .fit)
            .overlay { content }
            .environmentPreviewClip()
            .frame(
                maxWidth: min(
                    baseSize.width * maximumScale, maximumHeight * baseSize.width / baseSize.height)
            )
    }
}

struct FixedSizeEnvWrapper<Content: View>: View {
    let baseSize: CGSize
    @ViewBuilder let content: Content
    @Environment(\.previewMaximumScale) private var maximumScale

    var body: some View {
        EnvPreviewFrame(baseSize: baseSize) {
            GeometryReader { proxy in
                let scale = min(proxy.size.width / baseSize.width, maximumScale)
                content
                    .frame(width: baseSize.width, height: baseSize.height)
                    .scaleEffect(scale, anchor: .topLeading)
            }
        }
        .previewInset()
    }
}
