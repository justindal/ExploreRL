import Foundation

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case library = "Library"
    case train = "Train"
    case explore = "Explore"
    case settings = "Settings"

    var id: Self { self }

    var compactTab: AppTab {
        switch self {
        case .home, .explore, .settings: .home
        case .library, .train: self
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .library: "archivebox"
        case .train: "waveform"
        case .explore: "graduationcap"
        case .settings: "gear"
        }
    }
}
