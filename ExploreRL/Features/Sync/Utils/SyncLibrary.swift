import CloudKit
import Foundation

/// Applies changes from iCloud to the saved agents and works out what this device still has to send.
///
/// It never talks to the network. ``LibrarySync`` moves the records.
nonisolated final class SyncLibrary {
    struct Work: Equatable {
        var uploads: [UUID] = []
        var deletions: [UUID] = []
        var downloads: [UUID] = []
    }

    let storage: SessionStorage
    private(set) var ledger: SyncLedger
    private let deviceName: String
    private var uploadDirectories: [UUID: URL] = [:]

    private var ledgerFile: URL { storage.syncDirectory.appending(path: "ledger.json") }

    /// Throws when the ledger exists but can't be read yet, such as before the device is unlocked.
    init(storage: SessionStorage, deviceName: String) throws {
        self.storage = storage
        self.deviceName = deviceName
        ledger = SyncLedger()
        try FileManager.default.createDirectory(
            at: storage.syncDirectory, withIntermediateDirectories: true)
        if ledgerFile.fileExists {
            let data = try Data(contentsOf: ledgerFile)
            ledger = (try? JSONDecoder().decode(SyncLedger.self, from: data)) ?? SyncLedger()
        }
    }

    func updateLedger(_ change: (inout SyncLedger) -> Void) throws {
        change(&ledger)
        try JSONEncoder().encode(ledger).write(to: ledgerFile, options: .atomic)
    }

    /// Forgets what is in iCloud. The agents on this device stay.
    static func forget(in storage: SessionStorage) throws {
        guard storage.syncDirectory.fileExists else { return }
        try FileManager.default.removeItem(at: storage.syncDirectory)
    }

    func work() -> Work {
        var work = Work()
        for session in storage.listSessions() where storage.folder(for: session.id).url.fileExists {
            guard !ledger.needsDownload.contains(session.id),
                !session.version.matches(ledger.agents[session.id]?.version)
            else { continue }
            work.uploads.append(session.id)
        }
        for id in storage.notedDeletions() {
            if storage.folder(for: id).url.fileExists {
                storage.forgetDeletion(of: id)
            } else if ledger.agents[id] != nil {
                work.deletions.append(id)
            }
        }
        var downloads = ledger.needsDownload
        for (id, agent) in ledger.agents where !work.deletions.contains(id) {
            let canOpenNow = agent.requiredFormat.map { $0 <= AgentRecord.format } ?? false
            if canOpenNow || !storage.folder(for: id).url.fileExists { downloads.insert(id) }
        }
        work.downloads = downloads.subtracting(work.deletions).sorted { $0.uuidString < $1.uuidString }
        return work
    }
}

// MARK: - Sending

nonisolated extension SyncLibrary {
    /// The record that brings iCloud up to date, or `nil` when there is nothing to send.
    ///
    /// A rename sends only the name. The files go along when the training changed.
    func makeRecord(for id: UUID) throws -> CKRecord? {
        guard case .saved(let session) = storage.localAgent(id) else { return nil }
        let known = ledger.agents[id]
        guard !session.version.matches(known?.version) else { return nil }
        let record = AgentRecord.record(for: id, systemFields: known?.systemFields)
        guard session.trainingRevision != known?.version.revision else {
            record.set(session.version)
            return record
        }
        discardUpload(of: id)
        let directory = try storage.makeStagingDirectory()
        do {
            let (version, package) = try storage.makePackage(for: id, in: directory)
            record.set(version)
            record.set(package)
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
        uploadDirectories[id] = directory
        return record
    }

    func didSave(_ record: CKRecord) throws {
        guard let id = AgentRecord.agentID(for: record.recordID) else { return }
        discardUpload(of: id)
        guard let version = record.agentVersion else { return try needsDownload(id) }
        try updateLedger {
            $0.hasZone = true
            $0.agents[id] = SyncLedger.Agent(
                version: version, systemFields: AgentRecord.systemFields(of: record))
        }
    }

    func didDelete(_ id: UUID) throws {
        try updateLedger {
            $0.agents[id] = nil
            $0.needsDownload.remove(id)
        }
        storage.forgetDeletion(of: id)
    }

    func discardUpload(of id: UUID) {
        guard let directory = uploadDirectories.removeValue(forKey: id) else { return }
        try? FileManager.default.removeItem(at: directory)
    }

    func needsDownload(_ id: UUID) throws {
        try updateLedger { $0.needsDownload.insert(id) }
    }

    /// Whether an agent deleted here got new training on another device, so it has to stay.
    func hasNewTraining(_ revision: String, sinceDeletionOf id: UUID) -> Bool {
        revision != ledger.agents[id]?.version.revision && revision != storage.deletedRevision(of: id)
    }

    func cancelDeletion(of id: UUID) throws {
        try needsDownload(id)
        storage.forgetDeletion(of: id)
    }

    /// Starts over in an empty zone, so that every agent uploads again.
    func startOver(accountID: String?) throws {
        try updateLedger {
            $0 = SyncLedger()
            $0.accountID = accountID
        }
        for id in storage.notedDeletions() { storage.forgetDeletion(of: id) }
    }
}

// MARK: - Receiving

nonisolated extension SyncLibrary {
    func receive(_ record: CKRecord) throws {
        guard record.recordType == AgentRecord.type else { return }
        guard let remote = RemoteAgent(record) else { throw SyncStorageError.incompleteRecord }
        let known = ledger.agents[remote.id]?.version
        if storage.notedDeletions().contains(remote.id) {
            guard hasNewTraining(remote.version.revision, sinceDeletionOf: remote.id) else {
                return try remember(remote, record)
            }
            storage.forgetDeletion(of: remote.id)
        }
        do {
            try apply(remote, known: known)
        } catch SyncStorageError.changedMeanwhile {
            try apply(remote, known: known)
        } catch {
            try needsDownload(remote.id)
            throw error
        }
        try remember(remote, record)
    }

    func receiveDeletion(of id: UUID) throws {
        let known = ledger.agents[id]?.version
        switch storage.localAgent(id) {
        case .missing, .recentRun: break
        case .unreadable:
            if known != nil { try storage.removeSynced(id, expecting: known) }
        case .saved(let session):
            if session.trainingRevision == known?.revision {
                do {
                    try storage.removeSynced(id, expecting: known)
                } catch SyncStorageError.changedMeanwhile {}
            }
        }
        try didDelete(id)
    }

    private func remember(_ remote: RemoteAgent, _ record: CKRecord) throws {
        try updateLedger {
            $0.hasZone = true
            $0.needsDownload.remove(remote.id)
            $0.agents[remote.id] = SyncLedger.Agent(
                version: remote.version, systemFields: AgentRecord.systemFields(of: record),
                requiredFormat: remote.needsNewerApp ? remote.format : nil)
        }
    }

    private func apply(_ remote: RemoteAgent, known: AgentVersion?) throws {
        switch storage.localAgent(remote.id) {
        case .missing:
            try install(remote, name: remote.version.name, replacing: nil)
        case .unreadable:
            if remote.version.revision == known?.revision, !opensNow(remote) {
                try storage.renameUnreadable(remote.id, to: remote.version)
            } else {
                try install(remote, name: remote.version.name, replacing: nil)
            }
        case .recentRun(let run):
            try storage.moveAside(remote.id, name: run.name)
            try install(remote, name: remote.version.name, replacing: nil)
        case .saved(let session):
            try merge(remote, into: session.version, known: known)
        }
    }

    private func opensNow(_ remote: RemoteAgent) -> Bool {
        ledger.agents[remote.id]?.requiredFormat != nil && !remote.needsNewerApp
    }

    private func merge(
        _ remote: RemoteAgent, into local: AgentVersion, known: AgentVersion?
    ) throws {
        let merge = AgentMerge(base: known, local: local, remote: remote.version)
        switch merge.training {
        case .keepLocal:
            guard merge.name != local.name else { return }
            let renamed = AgentVersion(
                name: merge.name, renamedAt: merge.renamedAt, revision: local.revision)
            try storage.rename(remote.id, to: renamed, replacing: local)
        case .takeRemote:
            try install(remote, name: merge.name, renamedAt: merge.renamedAt, replacing: local)
        case .keepBoth:
            guard remote.needsNewerApp || remote.package != nil else {
                throw SyncStorageError.incompleteRecord
            }
            try storage.moveAside(remote.id, name: nameForCopy(of: local.name))
            try install(remote, name: remote.version.name, replacing: nil)
        }
    }

    private func install(
        _ remote: RemoteAgent, name: String, renamedAt: Date? = nil, replacing local: AgentVersion?
    ) throws {
        guard !remote.needsNewerApp else {
            return try storage.installPlaceholder(for: remote.id, name: name)
        }
        guard let package = remote.package else { throw SyncStorageError.incompleteRecord }
        try storage.install(
            package, for: remote.id, name: name, renamedAt: renamedAt ?? remote.version.renamedAt,
            replacing: local)
    }

    private func nameForCopy(of name: String) -> String {
        SessionName.suggested(
            for: "\(name) (\(deviceName))", existing: storage.listSessions().map(\.name))
    }
}
