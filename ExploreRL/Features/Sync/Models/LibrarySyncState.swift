import Foundation

nonisolated struct LibrarySyncState: Equatable, Sendable {
    enum Status: Equatable, Sendable {
        case off
        case working
        case upToDate
        case signedOut
        /// Another iCloud account is signed in, and nobody has said yet that it may have the agents.
        case otherAccount
        case iCloudFull
        /// The copies in iCloud were deleted elsewhere, which turned sync off here.
        case copiesDeleted
        case failed(String)
    }

    var status = Status.off
    /// Agents whose newest version isn't in iCloud yet.
    var notUploaded: Set<UUID> = []
    var lastSynced: Date?
    /// Goes up when sync changes the agents on this device.
    var changeCount = 0
}
