import SwiftUI

extension EnvironmentValues {
    @Entry var homeRunNamespace: Namespace.ID?
}

private struct HomeRunSourceModifier: ViewModifier {
    let source: HomeRun.Source
    let cornerRadius: CGFloat
    @Environment(\.homeRunNamespace) private var namespace

    func body(content: Content) -> some View {
        #if os(iOS)
            if let namespace {
                content.matchedTransitionSource(id: source, in: namespace) {
                    $0.clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                }
            } else {
                content
            }
        #else
            content
        #endif
    }
}

extension View {
    func homeRunSource(_ source: HomeRun.Source, cornerRadius: CGFloat) -> some View {
        modifier(HomeRunSourceModifier(source: source, cornerRadius: cornerRadius))
    }
}
