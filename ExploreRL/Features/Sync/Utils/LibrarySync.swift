import CloudKit
import Foundation
import os

/// Keeps the saved agents the same on every device of a person through their private iCloud database.
actor LibrarySync {
    nonisolated static let containerID = "iCloud.ExploreRL"
    private static let log = Logger(subsystem: "ExploreRL", category: "Sync")
    private static let uploadsPerBatch = 4

    let states: AsyncStream<LibrarySyncState>
    private let continuation: AsyncStream<LibrarySyncState>.Continuation
    private let storage: SessionStorage
    private let deviceName: String

    private var state = LibrarySyncState()
    private var library: SyncLibrary?
    private var engine: CKSyncEngine?
    private var downloads: Task<Void, Never>?
    private var failures: [UUID: String] = [:]
    private var isFull = false
    private var activity = 0

    init(storage: SessionStorage = .shared, deviceName: String) {
        self.storage = storage
        self.deviceName = deviceName
        (states, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    }

    // MARK: - Turning sync on and off

    func start() async {
        guard engine == nil else { return }
        do {
            let library = try self.library ?? SyncLibrary(storage: storage, deviceName: deviceName)
            self.library = library
            guard await isSignedInToSameAccount(library) else { return }
            let status = try? await container.accountStatus()
            guard engine == nil, self.library === library else { return }
            startEngine(library)
            if status == .noAccount || status == .restricted { publish(.signedOut) }
        } catch {
            fail(error)
        }
    }

    /// Stops syncing. Agents stay both on this device and in iCloud.
    func stop() async {
        await stopEngine()
        library = nil
        try? SyncLibrary.forget(in: storage)
        publish(.off)
    }

    /// Allows the agents on this device into the iCloud account that is signed in now.
    func useCurrentAccount() async {
        do {
            await stopEngine()
            let account = try await container.userRecordID().recordName
            let library = try self.library ?? SyncLibrary(storage: storage, deviceName: deviceName)
            self.library = library
            try library.startOver(accountID: account)
            startEngine(library)
        } catch {
            fail(error)
        }
    }

    /// Removes every agent from iCloud and stops syncing. Agents stay on this device.
    func deleteCopies() async throws {
        let wasSyncing = library != nil
        await stopEngine()
        do {
            _ = try await container.privateCloudDatabase.deleteRecordZone(withID: AgentRecord.zoneID)
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
        } catch {
            if wasSyncing { await start() }
            throw error
        }
        await stop()
    }

    /// Fetches and sends everything now, including what failed before.
    func syncNow() async {
        failures = [:]
        isFull = false
        guard let engine else { return await start() }
        queueWork()
        do {
            try await engine.fetchChanges()
            try await engine.sendChanges()
        } catch {
            Self.log.error("Syncing failed: \(String(reflecting: error), privacy: .public)")
        }
        publish()
    }

    // MARK: - Engine

    private var container: CKContainer { CKContainer(identifier: Self.containerID) }

    private func startEngine(_ library: SyncLibrary) {
        var configuration = CKSyncEngine.Configuration(
            database: container.privateCloudDatabase,
            stateSerialization: library.ledger.engineState, delegate: self)
        configuration.automaticallySync = true
        let engine = CKSyncEngine(configuration)
        self.engine = engine
        failures = [:]
        isFull = false
        activity = 0
        storage.onChange { [weak self] in
            Task { await self?.queueWork() }
        }
        if !library.ledger.hasZone { addZone(to: engine) }
        queueWork()
    }

    private func stopEngine() async {
        storage.onChange(nil)
        downloads?.cancel()
        downloads = nil
        let engine = engine
        self.engine = nil
        await engine?.cancelOperations()
    }

    /// Stops from inside an event, where waiting for the engine would never end.
    private func abandonEngine() {
        let old = engine
        engine = nil
        storage.onChange(nil)
        downloads?.cancel()
        downloads = nil
        Task { await old?.cancelOperations() }
    }

    private func addZone(to engine: CKSyncEngine) {
        engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: AgentRecord.zoneID))])
    }

    private func isSignedInToSameAccount(_ library: SyncLibrary) async -> Bool {
        guard let account = library.ledger.accountID else { return true }
        guard let current = try? await container.userRecordID().recordName else { return true }
        if current != account { publish(.otherAccount) }
        return current == account
    }

    /// Tells the engine what this device has to send, and downloads what it lacks.
    private func queueWork() {
        guard let engine, let library else { return }
        let work = library.work()
        var wanted = Set<CKSyncEngine.PendingRecordZoneChange>()
        for id in work.uploads where !isFull && failures[id] == nil {
            wanted.insert(.saveRecord(AgentRecord.recordID(for: id)))
        }
        for id in work.deletions where failures[id] == nil {
            wanted.insert(.deleteRecord(AgentRecord.recordID(for: id)))
        }
        let pending = Set(engine.state.pendingRecordZoneChanges)
        engine.state.remove(pendingRecordZoneChanges: Array(pending.subtracting(wanted)))
        engine.state.add(pendingRecordZoneChanges: Array(wanted.subtracting(pending)))
        state.notUploaded = Set(work.uploads)
        download(work.downloads.filter { failures[$0] == nil })
        publish()
    }

    private func download(_ ids: [UUID]) {
        guard downloads == nil, !ids.isEmpty else { return }
        downloads = Task {
            for id in ids {
                guard !Task.isCancelled else { return }
                await download(id)
            }
            guard !Task.isCancelled else { return }
            downloads = nil
            queueWork()
        }
    }

    private func download(_ id: UUID) async {
        let result: Result<CKRecord, any Error>
        do {
            result = .success(
                try await container.privateCloudDatabase.record(for: AgentRecord.recordID(for: id)))
        } catch {
            result = .failure(error)
        }
        guard !Task.isCancelled, let library else { return }
        do {
            switch result {
            case .success(let record):
                try library.receive(record)
                state.changeCount += 1
            case .failure(let error as CKError) where error.code == .unknownItem:
                try library.receiveDeletion(of: id)
                state.changeCount += 1
            case .failure(let error):
                throw error
            }
        } catch {
            note(error, for: id)
        }
    }

    // MARK: - Status

    private func note(_ error: any Error, for id: UUID) {
        Self.log.error("Syncing \(id) failed: \(String(reflecting: error), privacy: .public)")
        failures[id] = error.localizedDescription
    }

    private func fail(_ error: any Error) {
        Self.log.error("Sync stopped: \(String(reflecting: error), privacy: .public)")
        publish(.failed(error.localizedDescription))
    }

    private func publish() {
        guard engine != nil, state.status != .signedOut else { return }
        let hasWork = !state.notUploaded.isEmpty || downloads != nil || activity > 0
        if isFull {
            publish(.iCloudFull)
        } else if let failure = failures.values.first {
            publish(.failed(failure))
        } else {
            publish(hasWork ? .working : .upToDate)
        }
    }

    private func publish(_ status: LibrarySyncState.Status) {
        state.status = status
        if status == .off || status == .copiesDeleted { state.notUploaded = [] }
        continuation.yield(state)
    }
}

// MARK: - CKSyncEngineDelegate

extension LibrarySync: CKSyncEngineDelegate {
    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard syncEngine === engine, let library else { return }
        do {
            switch event {
            case .stateUpdate(let update):
                try library.updateLedger { $0.engineState = update.stateSerialization }
                return
            case .accountChange(let change):
                try changeAccount(change, library)
            case .fetchedDatabaseChanges(let changes):
                try receive(changes, library)
            case .fetchedRecordZoneChanges(let changes):
                receive(changes, library)
            case .sentDatabaseChanges(let changes):
                if changes.savedZones.contains(where: { $0.zoneID.zoneName == AgentRecord.zoneID.zoneName }) {
                    try library.updateLedger { $0.hasZone = true }
                }
            case .sentRecordZoneChanges(let changes):
                try finishSending(changes, library)
            case .willFetchChanges, .willSendChanges:
                activity += 1
            case .didFetchChanges, .didSendChanges:
                activity = max(0, activity - 1)
                state.lastSynced = .now
            default:
                return
            }
        } catch {
            fail(error)
        }
        queueWork()
    }

    func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard syncEngine === engine, let library else { return nil }
        let scope = context.options.scope
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }
        var uploads: [CKRecord] = []
        var deletions: [CKRecord.ID] = []
        for change in pending {
            switch change {
            case .deleteRecord(let recordID):
                deletions.append(recordID)
            case .saveRecord(let recordID) where uploads.count < Self.uploadsPerBatch:
                guard let id = AgentRecord.agentID(for: recordID) else { continue }
                do {
                    if let record = try library.makeRecord(for: id) {
                        uploads.append(record)
                        continue
                    }
                } catch {
                    note(error, for: id)
                }
                syncEngine.state.remove(pendingRecordZoneChanges: [change])
            default:
                continue
            }
        }
        deletions = await confirmed(Array(deletions.prefix(100)), library)
        guard syncEngine === engine, !uploads.isEmpty || !deletions.isEmpty else { return nil }
        return CKSyncEngine.RecordZoneChangeBatch(
            recordsToSave: uploads, recordIDsToDelete: deletions, atomicByZone: false)
    }

    /// Leaves out agents that another device trained after they were deleted here.
    private func confirmed(
        _ deletions: [CKRecord.ID], _ library: SyncLibrary
    ) async -> [CKRecord.ID] {
        guard !deletions.isEmpty,
            let records = try? await container.privateCloudDatabase.records(
                for: deletions, desiredKeys: [AgentRecord.Field.revision])
        else { return [] }
        var hasKeptAgents = false
        let confirmed = deletions.filter { recordID in
            guard let id = AgentRecord.agentID(for: recordID) else { return false }
            switch records[recordID] {
            case .success(let record):
                guard let revision = record[AgentRecord.Field.revision] as? String,
                    library.hasNewTraining(revision, sinceDeletionOf: id)
                else { return true }
                try? library.cancelDeletion(of: id)
                hasKeptAgents = true
                return false
            case .failure(let error as CKError):
                return error.code == .unknownItem
            default:
                return false
            }
        }
        if hasKeptAgents { queueWork() }
        return confirmed
    }

    private func changeAccount(
        _ change: CKSyncEngine.Event.AccountChange, _ library: SyncLibrary
    ) throws {
        let account: CKRecord.ID
        switch change.changeType {
        case .signOut:
            return publish(.signedOut)
        case .signIn(let currentUser):
            account = currentUser
        case .switchAccounts(_, let currentUser):
            account = currentUser
        @unknown default:
            return
        }
        if library.ledger.accountID == nil {
            try library.updateLedger { $0.accountID = account.recordName }
        }
        guard library.ledger.accountID == account.recordName else {
            abandonEngine()
            return publish(.otherAccount)
        }
        state.status = .working
    }

    private func receive(
        _ changes: CKSyncEngine.Event.FetchedDatabaseChanges, _ library: SyncLibrary
    ) throws {
        for deletion in changes.deletions
        where deletion.zoneID.zoneName == AgentRecord.zoneID.zoneName && library.ledger.hasZone {
            switch deletion.reason {
            case .encryptedDataReset:
                try sendEverythingAgain(library)
            default:
                stopAfterCopiesWereDeleted()
            }
        }
    }

    private func receive(
        _ changes: CKSyncEngine.Event.FetchedRecordZoneChanges, _ library: SyncLibrary
    ) {
        for modification in changes.modifications {
            let record = modification.record
            do {
                try library.receive(record)
            } catch {
                guard let id = AgentRecord.agentID(for: record.recordID) else { continue }
                note(error, for: id)
            }
        }
        for deletion in changes.deletions {
            guard let id = AgentRecord.agentID(for: deletion.recordID) else { continue }
            do {
                try library.receiveDeletion(of: id)
            } catch {
                note(error, for: id)
            }
        }
        if !changes.modifications.isEmpty || !changes.deletions.isEmpty { state.changeCount += 1 }
    }

    private func finishSending(
        _ changes: CKSyncEngine.Event.SentRecordZoneChanges, _ library: SyncLibrary
    ) throws {
        for record in changes.savedRecords { try library.didSave(record) }
        for recordID in changes.deletedRecordIDs {
            guard let id = AgentRecord.agentID(for: recordID) else { continue }
            try library.didDelete(id)
        }
        for failure in changes.failedRecordSaves {
            guard let id = AgentRecord.agentID(for: failure.record.recordID) else { continue }
            library.discardUpload(of: id)
            try handle(failure.error, for: id, isDeletion: false, library)
        }
        for (recordID, error) in changes.failedRecordDeletes {
            guard let id = AgentRecord.agentID(for: recordID) else { continue }
            try handle(error, for: id, isDeletion: true, library)
        }
    }

    private func handle(
        _ error: CKError, for id: UUID, isDeletion: Bool, _ library: SyncLibrary
    ) throws {
        guard engine != nil else { return }
        switch error.code {
        case .serverRecordChanged:
            try library.needsDownload(id)
        case .unknownItem:
            if isDeletion { try library.didDelete(id) } else { try library.receiveDeletion(of: id) }
            state.changeCount += 1
        case .quotaExceeded:
            isFull = true
        case .userDeletedZone:
            stopAfterCopiesWereDeleted()
        case .zoneNotFound:
            if error.userInfo[CKErrorUserDidResetEncryptedDataKey] != nil {
                try sendEverythingAgain(library)
            } else if library.ledger.hasZone {
                stopAfterCopiesWereDeleted()
            } else if let engine {
                addZone(to: engine)
            }
        case .networkFailure, .networkUnavailable, .zoneBusy, .serviceUnavailable,
            .requestRateLimited, .notAuthenticated, .accountTemporarilyUnavailable,
            .operationCancelled, .batchRequestFailed:
            Self.log.debug("Sending \(id) will be tried again: \(error, privacy: .public)")
        default:
            note(error, for: id)
        }
    }

    private func sendEverythingAgain(_ library: SyncLibrary) throws {
        let engineState = library.ledger.engineState
        try library.startOver(accountID: library.ledger.accountID)
        try library.updateLedger { $0.engineState = engineState }
        guard let engine else { return }
        addZone(to: engine)
    }

    private func stopAfterCopiesWereDeleted() {
        abandonEngine()
        library = nil
        try? SyncLibrary.forget(in: storage)
        publish(.copiesDeleted)
    }
}
