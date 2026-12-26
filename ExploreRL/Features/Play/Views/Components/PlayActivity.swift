import SwiftUI

#if os(iOS)
    import UIKit
#else
    import AppKit
#endif

struct PlayActivity: ViewModifier {
    let onChange: (Bool) -> Void

    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: Self.resigned)) { _ in onChange(false) }
            .onReceive(NotificationCenter.default.publisher(for: Self.activated)) { _ in onChange(true) }
    }

    #if os(iOS)
        private static let resigned = UIApplication.willResignActiveNotification
        private static let activated = UIApplication.didBecomeActiveNotification
    #else
        private static let resigned = NSApplication.didResignActiveNotification
        private static let activated = NSApplication.didBecomeActiveNotification
    #endif
}
