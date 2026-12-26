import SwiftUI

struct PlayWideLayout: Layout {
    let ratios: ClosedRange<Double>
    var agentShare = 0.56
    var spacing = 32.0
    var scoreSpacing = 12.0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 900, height: 600))
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        let hasAgent = subviews.count == 4
        let scores = hasAgent ? [subviews[0], subviews[2]] : [subviews[0]]
        let shares = hasAgent ? [1, agentShare] : [1]
        let gaps = hasAgent ? spacing : 0
        let widest = max(0, bounds.width - gaps) / shares.reduce(0, +)
        let scoreHeight =
            scores.map { $0.sizeThatFits(ProposedViewSize(width: widest * 0.5, height: nil)).height }
            .max() ?? 0
        let boardHeight = max(0, bounds.height - scoreHeight - scoreSpacing)
        let playerWidth = min(widest, boardHeight * ratios.upperBound)
        let total = playerWidth * shares.reduce(0, +) + gaps
        let boardTop = bounds.minY + scoreHeight + scoreSpacing
        var x = bounds.midX - total / 2

        for (index, share) in shares.enumerated() {
            let width = playerWidth * share
            subviews[index * 2].place(
                at: CGPoint(x: x, y: bounds.minY),
                proposal: ProposedViewSize(width: width, height: scoreHeight))
            subviews[index * 2 + 1].place(
                at: CGPoint(x: x, y: boardTop),
                proposal: ProposedViewSize(width: width, height: boardHeight))
            x += width + gaps
        }
    }
}
