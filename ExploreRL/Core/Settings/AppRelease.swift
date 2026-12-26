import Foundation

nonisolated enum AppRelease {
    static var version: String? {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    }
}

/// The Gymnazo release that `Package.resolved` points at. Update both values with the package.
nonisolated enum GymnazoRelease {
    static let version = "0.19.1"
    static let revision = "c991acf9bdbc049eda787195bc8313ac080525f1"
}
