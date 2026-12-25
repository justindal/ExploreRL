import CoreGraphics

struct StagePopOut: Equatable {
    static let distance: CGFloat = 44
    static let margin: CGFloat = 16
    static let pinnedTop: CGFloat = 10

    let progress: CGFloat
    let scale: CGFloat
    let top: CGFloat
    let topRadius: CGFloat
    let bottomRadius: CGFloat

    init(offset: CGFloat, size: CGSize, topInset: CGFloat) {
        let fullHeight = max(1, size.height + topInset)
        guard offset > 0, size.width > Self.margin * 2 else {
            progress = 0
            scale = 1 + max(0, -offset) / fullHeight
            top = -topInset
            topRadius = 0
            bottomRadius = Self.barRadius
            return
        }
        let progress = min(1, offset / Self.distance)
        let scale = 1 - progress * Self.margin * 2 / size.width
        let pinned = size.height - (size.height - offset - Self.pinnedTop) / scale
        let cardTop = min(size.height, max(0, pinned))
        self.progress = progress
        self.scale = scale
        top = -topInset + (cardTop + topInset) * progress
        topRadius = Self.cardRadius * progress / scale
        bottomRadius = (Self.barRadius + (Self.cardRadius - Self.barRadius) * progress) / scale
    }

    private static let barRadius: CGFloat = 32
    private static let cardRadius: CGFloat = 26
}
