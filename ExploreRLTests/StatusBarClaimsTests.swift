import SwiftUI
import Testing

@testable import ExploreRL

struct StatusBarClaimsTests {
    private let home = UUID()
    private let detail = UUID()

    @Test func newestPageWins() {
        var claims = StatusBarClaims()
        claims.add(home, colorScheme: .dark)
        claims.add(detail, colorScheme: .light)
        #expect(claims.active == .light)
        claims.remove(detail)
        #expect(claims.active == .dark)
        claims.remove(home)
        #expect(claims.active == nil)
    }

    @Test func updatingACoveredPageKeepsTheVisibleOne() {
        var claims = StatusBarClaims()
        claims.add(home, colorScheme: .dark)
        claims.add(detail, colorScheme: .dark)
        claims.update(home, colorScheme: .light)
        #expect(claims.active == .dark)
    }

    @Test func updatingARemovedPageDoesNothing() {
        var claims = StatusBarClaims()
        claims.update(home, colorScheme: .light)
        #expect(claims.active == nil)
    }

    @Test func cancelledBackSwipeRestoresTheVisiblePage() {
        var claims = StatusBarClaims()
        claims.add(detail, colorScheme: .light)
        claims.add(home, colorScheme: .dark)
        claims.remove(home)
        #expect(claims.active == .light)
    }
}
