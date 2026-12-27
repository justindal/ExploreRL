import Foundation

enum LibraryRoute: Hashable {
    case agent(UUID)
    case comparison(UUID, UUID)
    case presets
    case preset(UUID)
}
