#if os(iOS)
import SwiftUI

@MainActor
final class StatusBarStyler {
    static let shared = StatusBarStyler()

    var claims = StatusBarClaims() {
        didSet { apply(claims.active) }
    }
    private let controller = StatusBarController()
    private var window: UIWindow?

    private func apply(_ colorScheme: ColorScheme?) {
        if window == nil, colorScheme != nil { window = makeWindow() }
        controller.style = colorScheme.map { $0 == .light ? .darkContent : .lightContent } ?? .default
        window?.isHidden = colorScheme == nil
    }

    private func makeWindow() -> UIWindow? {
        guard UIDevice.current.userInterfaceIdiom == .phone,
            let scene = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first
        else { return nil }
        let window = UIWindow(windowScene: scene)
        window.windowLevel = .normal + 1
        window.backgroundColor = .clear
        window.isUserInteractionEnabled = false
        window.accessibilityElementsHidden = true
        window.rootViewController = controller
        return window
    }
}

private final class StatusBarController: UIViewController {
    var style = UIStatusBarStyle.default {
        didSet {
            if style != oldValue { setNeedsStatusBarAppearanceUpdate() }
        }
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { style }
}
#endif
