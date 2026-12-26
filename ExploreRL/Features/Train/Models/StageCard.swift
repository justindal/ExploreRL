import CoreGraphics

enum StageCard {
    static let margin: CGFloat = 16
    static let topGap: CGFloat = 10
    static let cornerRadius: CGFloat = 26

    static func hiddenTop(minY: CGFloat, height: CGFloat) -> CGFloat {
        min(height, max(0, topGap - minY))
    }
}
