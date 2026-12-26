import SwiftUI

extension EnvironmentValues {
    @Entry var stageFold = 0.0
}

struct StageFold: ViewModifier, Animatable {
    var amount: Double
    var spacing: CGFloat = 0
    var foldedSpacing: CGFloat = 0

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func body(content: Content) -> some View {
        StageFoldLayout(amount: amount, spacing: spacing, foldedSpacing: foldedSpacing) {
            if amount < 1 {
                content
                    .environment(\.stageFold, amount)
                    .opacity(1 - amount)
                    .transition(.identity)
            }
        }
    }
}

private struct StageFoldLayout: Layout {
    let amount: Double
    let spacing: CGFloat
    let foldedSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let size = subviews.first?.sizeThatFits(proposal) ?? .zero
        return CGSize(width: size.width, height: max(0, size.height * (1 - amount) + gap))
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        subviews.first?.place(
            at: CGPoint(x: bounds.minX, y: bounds.maxY - gap), anchor: .bottomLeading,
            proposal: proposal)
    }

    private var gap: CGFloat { spacing * (1 - amount) + foldedSpacing * amount }
}
