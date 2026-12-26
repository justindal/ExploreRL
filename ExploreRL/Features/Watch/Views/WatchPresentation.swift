import SwiftUI

private struct WatchPresentation: ViewModifier {
    @State private var request: WatchRequest?

    func body(content: Content) -> some View {
        content
            .environment(\.openWatch, OpenWatchAction { request = $0 })
            #if os(iOS)
                .fullScreenCover(item: $request) {
                    WatchView(session: $0.session).readsInterfaceStyle()
                }
            #else
                .sheet(item: $request) {
                    WatchView(session: $0.session)
                    .frame(minWidth: 820, idealWidth: 1180, minHeight: 520, idealHeight: 640)
                    .readsInterfaceStyle()
                }
            #endif
    }
}

extension View {
    func presentsWatch() -> some View {
        modifier(WatchPresentation())
    }
}
