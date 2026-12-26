import CloudKit
import Foundation

/// An agent as it arrives from iCloud.
nonisolated struct RemoteAgent {
    let id: UUID
    let version: AgentVersion
    let format: Int
    let package: AgentPackage?

    init?(_ record: CKRecord) {
        guard let id = AgentRecord.agentID(for: record.recordID),
            let version = record.agentVersion
        else { return nil }
        self.id = id
        self.version = version
        format = record[AgentRecord.Field.format] as? Int ?? 1
        package = AgentPackage(record)
    }

    var needsNewerApp: Bool { format > AgentRecord.format }
}

/// The files of an agent that travel between devices. Replay data isn't one of them.
nonisolated struct AgentPackage {
    let summary: Data
    let history: URL?
    let checkpoint: URL?
    let versions: URL?

    init(summary: Data, history: URL?, checkpoint: URL?, versions: URL?) {
        self.summary = summary
        self.history = history
        self.checkpoint = checkpoint
        self.versions = versions
    }

    /// Fails when the record came without its files.
    fileprivate init?(_ record: CKRecord) {
        guard let summary = record.encryptedValues[AgentRecord.Field.summary] as? Data
        else { return nil }
        let history = record[AgentRecord.Field.history] as? CKAsset
        let checkpoint = record[AgentRecord.Field.checkpoint] as? CKAsset
        let versions = record[AgentRecord.Field.versions] as? CKAsset
        guard history == nil || history?.fileURL != nil,
            checkpoint == nil || checkpoint?.fileURL != nil,
            versions == nil || versions?.fileURL != nil
        else { return nil }
        self.init(
            summary: summary, history: history?.fileURL, checkpoint: checkpoint?.fileURL,
            versions: versions?.fileURL)
    }
}
