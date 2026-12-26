import CloudKit
import Foundation

/// The layout of a saved agent in the person's private iCloud database.
///
/// Fields can't be removed or change their type once they are in the production database.
nonisolated enum AgentRecord {
    static let format = 1
    static let type = "Agent"
    static let zoneID = CKRecordZone.ID(
        zoneName: "Agents", ownerName: CKCurrentUserDefaultName)

    enum Field {
        static let format = "format"
        static let name = "name"
        static let renamedAt = "renamedAt"
        static let revision = "revision"
        static let summary = "summary"
        static let history = "history"
        static let checkpoint = "checkpoint"
        static let versions = "versions"
    }

    static func recordID(for id: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
    }

    static func agentID(for recordID: CKRecord.ID) -> UUID? {
        recordID.zoneID.zoneName == zoneID.zoneName ? UUID(uuidString: recordID.recordName) : nil
    }

    /// A record for sending changes. Without system fields, it stands for a new agent.
    static func record(for id: UUID, systemFields: Data?) -> CKRecord {
        guard let systemFields,
            let coder = try? NSKeyedUnarchiver(forReadingFrom: systemFields)
        else { return CKRecord(recordType: type, recordID: recordID(for: id)) }
        coder.requiresSecureCoding = true
        defer { coder.finishDecoding() }
        return CKRecord(coder: coder) ?? CKRecord(recordType: type, recordID: recordID(for: id))
    }

    static func systemFields(of record: CKRecord) -> Data {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        coder.finishEncoding()
        return coder.encodedData
    }
}

nonisolated extension CKRecord {
    var agentVersion: AgentVersion? {
        guard let revision = self[AgentRecord.Field.revision] as? String,
            let name = encryptedValues[AgentRecord.Field.name] as? String
        else { return nil }
        return AgentVersion(
            name: name, renamedAt: self[AgentRecord.Field.renamedAt] as? Date, revision: revision)
    }

    func set(_ version: AgentVersion) {
        self[AgentRecord.Field.format] = AgentRecord.format
        self[AgentRecord.Field.revision] = version.revision
        self[AgentRecord.Field.renamedAt] = version.renamedAt
        encryptedValues[AgentRecord.Field.name] = version.name
    }

    func set(_ package: AgentPackage) {
        encryptedValues[AgentRecord.Field.summary] = package.summary
        self[AgentRecord.Field.history] = package.history.map(CKAsset.init(fileURL:))
        self[AgentRecord.Field.checkpoint] = package.checkpoint.map(CKAsset.init(fileURL:))
        self[AgentRecord.Field.versions] = package.versions.map(CKAsset.init(fileURL:))
    }
}
