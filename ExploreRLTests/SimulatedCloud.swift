import CloudKit
import Foundation

@testable import ExploreRL

/// Stands in for iCloud. It refuses a change that was made without knowing the newest record.
final class SimulatedCloud {
    private struct Entry {
        var record: CKRecord
        var version: Int
    }

    private let directory = FileManager.default.temporaryDirectory
        .appending(path: "SimulatedCloud-\(UUID().uuidString)", directoryHint: .isDirectory)
    private var entries: [UUID: Entry] = [:]
    private(set) var log: [(id: UUID, version: Int)] = []
    private var version = 0
    private(set) var receivedFields: [[String]] = []

    var agentIDs: Set<UUID> { Set(entries.keys) }

    deinit { try? FileManager.default.removeItem(at: directory) }

    func record(for id: UUID) -> CKRecord? { entries[id]?.record }
    func version(of id: UUID) -> Int? { entries[id]?.version }

    func change(_ id: UUID, _ change: (CKRecord) -> Void) {
        version += 1
        change(entries[id]!.record)
        entries[id]!.version = version
        log.append((id, version))
    }

    /// Saves the fields that `record` has, or returns `false` when the sender's copy is outdated.
    func save(_ record: CKRecord, for id: UUID, knownVersion: Int?) throws -> Bool {
        guard entries[id]?.version == knownVersion else { return false }
        let stored = entries[id]?.record
            ?? CKRecord(recordType: record.recordType, recordID: record.recordID)
        version += 1
        for key in [AgentRecord.Field.format, AgentRecord.Field.revision, AgentRecord.Field.renamedAt] {
            stored[key] = record[key]
        }
        for key in [AgentRecord.Field.name, AgentRecord.Field.summary]
        where record.encryptedValues[key] != nil {
            stored.encryptedValues[key] = record.encryptedValues[key]
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for key in [
            AgentRecord.Field.history, AgentRecord.Field.checkpoint, AgentRecord.Field.versions,
        ] {
            guard let file = (record[key] as? CKAsset)?.fileURL else { continue }
            let copy = directory.appending(path: UUID().uuidString)
            try FileManager.default.copyItem(at: file, to: copy)
            stored[key] = CKAsset(fileURL: copy)
        }
        if record[AgentRecord.Field.checkpoint] != nil, record[AgentRecord.Field.versions] == nil {
            stored[AgentRecord.Field.versions] = nil
        }
        receivedFields.append(record.allKeys().sorted())
        entries[id] = Entry(record: stored, version: version)
        log.append((id, version))
        return true
    }

    func delete(_ id: UUID) {
        version += 1
        entries[id] = nil
        log.append((id, version))
    }
}

/// A device with its own storage that syncs with a simulated iCloud when told to.
final class SimulatedDevice {
    let fixture = SessionStorageFixture()
    let cloud: SimulatedCloud
    private(set) var library: SyncLibrary
    private let name: String
    private var knownVersions: [UUID: Int] = [:]
    private var position = 0

    var storage: SessionStorage { fixture.storage }
    var names: [String] { storage.listSessions().map(\.name).sorted() }

    init(_ name: String, _ cloud: SimulatedCloud) throws {
        self.name = name
        self.cloud = cloud
        library = try SyncLibrary(storage: fixture.storage, deviceName: name)
    }

    func relaunch() throws {
        library = try SyncLibrary(storage: storage, deviceName: name)
    }

    func sync() throws {
        try fetch()
        try send()
    }

    func fetch() throws {
        let changed = Set(cloud.log.filter { $0.version > position }.map(\.id))
        position = cloud.log.last?.version ?? 0
        for id in changed { try receive(id) }
    }

    func send() throws {
        for _ in 0..<5 {
            let work = library.work()
            guard work != SyncLibrary.Work() else { return }
            for id in work.downloads { try receive(id) }
            for id in work.uploads {
                guard let record = try library.makeRecord(for: id) else { continue }
                if try cloud.save(record, for: id, knownVersion: knownVersions[id]) {
                    knownVersions[id] = cloud.version(of: id)
                    try library.didSave(record)
                } else if cloud.record(for: id) == nil {
                    try receive(id)
                } else {
                    library.discardUpload(of: id)
                    try library.needsDownload(id)
                }
            }
            for id in work.deletions {
                if let revision = cloud.record(for: id)?.agentVersion?.revision,
                    library.hasNewTraining(revision, sinceDeletionOf: id)
                {
                    try library.cancelDeletion(of: id)
                } else {
                    cloud.delete(id)
                    knownVersions[id] = nil
                    try library.didDelete(id)
                }
            }
        }
    }

    private func receive(_ id: UUID) throws {
        knownVersions[id] = cloud.version(of: id)
        if let record = cloud.record(for: id) {
            try library.receive(record)
        } else {
            try library.receiveDeletion(of: id)
        }
    }

    // MARK: - What a person does

    @discardableResult
    func addAgent(_ name: String, id: UUID = UUID()) throws -> UUID {
        var session = SessionStorageFixture.session(id: id, name: name)
        session.revision = SavedSession.newRevision()
        try fixture.addAgent(session)
        return id
    }

    func train(_ id: UUID, weights: String, steps: Int = 9_000) throws {
        let checkpoint = fixture.root.appending(path: UUID().uuidString)
        try fixture.addCheckpoint(to: checkpoint, weights: weights)
        defer { try? FileManager.default.removeItem(at: checkpoint) }
        var run = SessionStorageFixture.session()
        run.results.currentTimestep = steps
        _ = try storage.updateAgent(
            id, with: run, history: SessionStorageFixture.state.history, checkpoint: checkpoint)
    }

    func weights(of id: UUID) throws -> String {
        let file = storage.folder(for: id).checkpoint.appending(path: "policy.safetensors")
        return String(decoding: try Data(contentsOf: file), as: UTF8.self)
    }

    func weights(named name: String) throws -> String {
        let session = storage.listSessions().first { $0.name == name }
        return try weights(of: session?.id ?? UUID())
    }
}
