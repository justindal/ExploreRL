import SwiftUI

extension View {
    /// Draws the thin edge that sets a light surface apart from the page in light mode.
    func outlined(in shape: some InsettableShape, isVisible: Bool = true) -> some View {
        overlay {
            if isVisible {
                shape
                    .strokeBorder(AppColor.outline)
                    .allowsHitTesting(false)
            }
        }
    }

    /// Draws the same thin edge along one side, where two panels of the page color meet.
    func outlined(edge: HorizontalAlignment) -> some View {
        overlay(alignment: Alignment(horizontal: edge, vertical: .center)) {
            AppColor.outline
                .frame(width: 1)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }

    func outlinedClip(in shape: some InsettableShape) -> some View {
        clipShape(shape)
            .outlined(in: shape)
    }

    func outlinedSurface(in shape: some InsettableShape) -> some View {
        background(AppColor.surface, in: shape)
            .outlined(in: shape)
    }
}

/// The background of one row in an inset grouped list, whose rows together form one outlined card.
struct GroupedRowSurface: View {
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: isFirst ? 26 : 0, bottomLeadingRadius: isLast ? 26 : 0,
            bottomTrailingRadius: isLast ? 26 : 0, topTrailingRadius: isFirst ? 26 : 0,
            style: .continuous)
        Color.clear
            .overlay {
                Color.clear
                    .outlinedSurface(in: shape)
                    .padding(.top, isFirst ? 0 : -1)
                    .padding(.bottom, isLast ? 0 : -1)
            }
            .clipped()
    }
}
