import SwiftUI

struct PlayBoardLayout: Layout {
    let ratios: ClosedRange<Double>

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let proposed = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 320, height: 320))
        guard proposed.width > 0, proposed.height > 0 else { return .zero }
        let ratio = min(max(proposed.width / proposed.height, ratios.lowerBound), ratios.upperBound)
        let width = min(proposed.width, proposed.height * ratio)
        return CGSize(width: width, height: width / ratio)
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }
}

extension PlayGame {
    var boardRatios: ClosedRange<Double> {
        self == .flappyBird ? 0.8...1.4 : 1...1
    }
}
