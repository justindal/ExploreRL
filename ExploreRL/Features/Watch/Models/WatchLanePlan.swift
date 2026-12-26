import CoreGraphics

/// Where a panel puts its picture and its text, so that the picture gets as large as possible.
struct WatchLanePlan: Equatable {
    static let sideLabelWidth = 92.0
    static let spacing = 14.0
    static let labelSpacing = 8.0

    let isLabelBeside: Bool
    let picture: CGSize

    init(size: CGSize, ratio: Double, labelHeight: Double) {
        let beside = Self.fit(
            ratio, width: size.width - Self.sideLabelWidth - Self.spacing, height: size.height)
        let above = Self.fit(
            ratio, width: size.width, height: size.height - labelHeight - Self.labelSpacing)
        isLabelBeside = beside.width > above.width
        picture = isLabelBeside ? beside : above
    }

    private static func fit(_ ratio: Double, width: Double, height: Double) -> CGSize {
        let width = max(0, min(width, height * ratio))
        return CGSize(width: width, height: width / ratio)
    }
}
