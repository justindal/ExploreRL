import SwiftUI

struct StatusBarClaims {
    private var claims: [(id: UUID, colorScheme: ColorScheme)] = []

    var active: ColorScheme? { claims.last?.colorScheme }

    mutating func add(_ id: UUID, colorScheme: ColorScheme) {
        remove(id)
        claims.append((id, colorScheme))
    }

    mutating func update(_ id: UUID, colorScheme: ColorScheme) {
        guard let index = claims.firstIndex(where: { $0.id == id }) else { return }
        claims[index].colorScheme = colorScheme
    }

    mutating func remove(_ id: UUID) {
        claims.removeAll { $0.id == id }
    }
}
