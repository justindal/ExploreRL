import SwiftUI

struct SidebarRowButtonStyle: ButtonStyle {
    var fill: Color?
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 11, style: .continuous)
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: minimumHeight, alignment: .leading)
            .background(fill ?? AppColor.ink.opacity(isHovering ? 0.05 : 0), in: shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .onHover { isHovering = $0 }
    }

    private var minimumHeight: CGFloat {
        #if os(macOS)
            34
        #else
            44
        #endif
    }
}
