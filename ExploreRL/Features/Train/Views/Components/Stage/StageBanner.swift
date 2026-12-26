import SwiftUI

struct StageBanner<Content: View>: View {
    let poster: EnvironmentPoster
    var hangsFromCorner = false
    @ViewBuilder let content: Content
    @Environment(\.stageTopInset) private var topInset
    @State private var frame = CGRect.zero

    var body: some View {
        content
            .environment(\.previewTopBleed, topInset)
            .mask { shape.padding(.top, popOut.top) }
            .overlay { edge }
            .background {
                shadow
                shape
                    .fill(poster.background)
                    .padding(.top, popOut.top)
            }
            .scaleEffect(popOut.scale, anchor: hangsFromCorner ? stretchAnchor : .bottom)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView(axis: .vertical)) } action: {
                frame = $0
            }
    }

    private var shadow: some View {
        shape
            .fill(poster.background)
            .shadow(color: .black.opacity(0.24 * popOut.progress), radius: 14, y: 8)
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: 56)
                    Color.black
                }
                .padding([.horizontal, .bottom], -44)
            }
            .padding(.top, popOut.top)
            .accessibilityHidden(true)
    }

    private var edge: some View {
        shape
            .strokeBorder(poster.ink.opacity(0.22), lineWidth: 1.5 / popOut.scale)
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(popOut.progress), location: 0.35),
                        .init(color: .black, location: 0.9),
                    ],
                    startPoint: .top, endPoint: .bottom)
            }
            .padding(.top, popOut.top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var popOut: StagePopOut {
        StagePopOut(offset: -frame.minY, size: frame.size, topInset: topInset)
    }

    private var stretchAnchor: UnitPoint { popOut.scale > 1 ? .bottomTrailing : .bottom }

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: popOut.topRadius, bottomLeadingRadius: popOut.bottomRadius,
            bottomTrailingRadius: popOut.bottomRadius, topTrailingRadius: popOut.topRadius,
            style: .continuous)
    }
}

private struct StageSkyModifier: ViewModifier {
    let color: Color
    @Environment(\.stageTopInset) private var topInset
    @Environment(\.stageFillsWidth) private var fillsWidth

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 220)
            .background { color.padding(.top, -topInset) }
    }
}

extension View {
    func stageSky(_ color: Color) -> some View {
        modifier(StageSkyModifier(color: color))
    }
}
