import SwiftUI

#if os(iOS)
private struct StatusBarColorScheme: ViewModifier {
    let colorScheme: ColorScheme
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { StatusBarStyler.shared.claims.add(id, colorScheme: colorScheme) }
            .onChange(of: colorScheme) {
                StatusBarStyler.shared.claims.update(id, colorScheme: colorScheme)
            }
            .onDisappear { StatusBarStyler.shared.claims.remove(id) }
    }
}

extension View {
    func statusBarColorScheme(_ colorScheme: ColorScheme) -> some View {
        modifier(StatusBarColorScheme(colorScheme: colorScheme))
    }
}
#endif
