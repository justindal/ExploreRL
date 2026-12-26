import SwiftUI

struct StageBanner<Content: View>: View {
    let poster: EnvironmentPoster
    @ViewBuilder let content: Content
    @Environment(\.stageFold) private var fold
    @Environment(\.stageHeaderIsPinned) private var isPinned
    @State private var frame = CGRect.zero

    var body: some View {
        content
            .environment(\.isStagePreview, true)
            .mask { card }
            .overlay { edge }
            .background {
                shadow
                card.foregroundStyle(poster.background)
            }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView(axis: .vertical)) } action: {
                frame = $0
            }
    }

    private var card: some View {
        shape.padding(.top, hiddenTop)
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
            .padding(.top, hiddenTop)
            .accessibilityHidden(true)
    }

    private var edge: some View {
        shape
            .strokeBorder(poster.ink.opacity(0.22), lineWidth: 1.5)
            .padding(.top, hiddenTop)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var hiddenTop: CGFloat {
        fold > 0 || isPinned ? 0 : StageCard.hiddenTop(minY: frame.minY, height: frame.height)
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
