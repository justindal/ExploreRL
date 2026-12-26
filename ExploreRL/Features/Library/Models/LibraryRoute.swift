import Foundation

enum LibraryRoute: Hashable {
    case agent(UUID)
    case comparison(UUID, UUID)
}
