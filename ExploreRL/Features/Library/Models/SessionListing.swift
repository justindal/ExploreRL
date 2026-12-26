import Foundation

nonisolated struct SessionListing: Equatable, Sendable {
    var sessions: [SavedSession] = []
    var recentRuns: [SavedSession] = []
    var unreadable: [UnreadableSession] = []

    var count: Int { sessions.count + unreadable.count }
}

nonisolated struct UnreadableSession: Identifiable, Equatable, Sendable {
    let folder: SessionFolder
    let name: String
    let reason: SessionReadError

    var id: URL { folder.url }
}
