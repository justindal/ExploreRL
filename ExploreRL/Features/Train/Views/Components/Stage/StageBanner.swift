import SwiftUI

struct StageBanner<Content: View>: View {
    let poster: EnvironmentPoster
    @ViewBuilder let content: Content

    var body: some View {
        content
            .environment(\.isStagePreview, true)
            .mask { shape }
            .overlay { edge }
            .background {
                shadow
                shape.foregroundStyle(poster.background)
            }
    }

    private var shadow: some View {
        shape
            .fill(poster.background)
            .shadow(color: .black.opacity(0.24), radius: 14, y: 8)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: 56)
                    Color.black
                }
                .padding([.horizontal, .bottom], -44)
            }
            .accessibilityHidden(true)
    }

    private var edge: some View {
        shape
            .strokeBorder(poster.ink.opacity(0.22), lineWidth: 1.5)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: StageCard.cornerRadius, style: .continuous)
    }
}

private struct StageSkyModifier: ViewModifier {
    let color: Color
    @Environment(\.stageFillsWidth) private var fillsWidth

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 220)
            .background(color)
    }
}

extension View {
    func stageSky(_ color: Color) -> some View {
        modifier(StageSkyModifier(color: color))
    }
}
