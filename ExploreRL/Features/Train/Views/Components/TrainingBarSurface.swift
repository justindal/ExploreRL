import SwiftUI

extension View {
    @ViewBuilder
    func trainingBarSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 38, style: .continuous)
        if #available(iOS 26, macOS 26, *) {
            background(AppColor.surface.opacity(0.7), in: shape)
                .glassEffect(.regular.interactive(), in: shape)
                .outlined(in: shape)
        } else {
            environment(\.colorScheme, .dark)
                .background {
                    shape
                        .fill(AppColor.runBar)
                        .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
                }
        }
    }
}
