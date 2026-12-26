import SwiftUI

private struct PlayPresentation: ViewModifier {
    @State private var request: PlayRequest?

    func body(content: Content) -> some View {
        content
            .environment(\.openPlay, OpenPlayAction { request = $0 })
            #if os(iOS)
                .fullScreenCover(item: $request) { PlayView(request: $0).readsInterfaceStyle() }
            #else
                .sheet(item: $request) {
                    PlayView(request: $0)
                    .frame(minWidth: 820, idealWidth: 1080, minHeight: 600, idealHeight: 760)
                    .readsInterfaceStyle()
                }
            #endif
    }
}

extension View {
    func presentsPlay() -> some View {
        modifier(PlayPresentation())
    }
}
