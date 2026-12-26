import Foundation

nonisolated enum AppRelease {
    static var version: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}

/// The Gymnazo release that `Package.resolved` points at. Update both values with the package.
nonisolated enum GymnazoRelease {
    static let version = "0.19.0"
    static let revision = "6dc3116c38386c8ced962f18d98afb613eb2e05a"
}
