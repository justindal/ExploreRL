import SwiftUI

extension View {
    func surfacePanel(padding: CGFloat = 20, horizontalPadding: CGFloat? = nil) -> some View {
        self
            .padding(.vertical, padding)
            .padding(.horizontal, horizontalPadding ?? padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppColor.surface)
            .clipShape(.rect(cornerRadius: 26, style: .continuous))
            .outlined(in: .rect(cornerRadius: 26, style: .continuous))
    }

    func paperList() -> some View {
        #if os(iOS)
            self
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(AppColor.paper)
        #else
            self
                .scrollContentBackground(.hidden)
                .background(AppColor.paper)
        #endif
    }

    func paperListRow() -> some View {
        #if os(iOS)
            self
                .listRowBackground(AppColor.paper)
                .listRowInsets(EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6))
        #else
            self
        #endif
    }
}
