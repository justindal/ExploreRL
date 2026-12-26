import CloudKit
import Foundation

/// What this device knows about the agents in iCloud.
nonisolated struct SyncLedger: Codable {
    struct Agent: Codable, Equatable {
        /// The version that this device and iCloud last had in common.
        var version: AgentVersion
        var systemFields: Data
        /// Set when the record needs a newer app, so only the agent's name is on this device.
        var requiredFormat: Int?
    }

    var accountID: String?
    var engineState: CKSyncEngine.State.Serialization?
    var hasZone = false
    var agents: [UUID: Agent] = [:]
    var needsDownload: Set<UUID> = []
}
