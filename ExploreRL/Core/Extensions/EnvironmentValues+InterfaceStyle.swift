import SwiftUI

extension EnvironmentValues {
    @Entry var usesPosters = false
}

private struct InterfaceStyleReader: ViewModifier {
    @AppStorage(AppPreferenceKeys.interfaceStyle) private var style = InterfaceStyle.posters

    func body(content: Content) -> some View {
        content.environment(\.usesPosters, style == .posters)
    }
}

extension View {
    func readsInterfaceStyle() -> some View {
        modifier(InterfaceStyleReader())
    }
}
