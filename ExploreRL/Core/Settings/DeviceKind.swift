#if os(iOS)
    import UIKit
#endif

enum DeviceKind: String {
    case phone = "iPhone"
    case pad = "iPad"
    case mac = "Mac"

    @MainActor static var current: DeviceKind {
        #if os(iOS)
            UIDevice.current.userInterfaceIdiom == .pad ? .pad : .phone
        #else
            .mac
        #endif
    }
}
