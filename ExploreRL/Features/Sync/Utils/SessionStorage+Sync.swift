import Foundation
import Synchronization

nonisolated enum SyncStorageError: Error {
    case changedMeanwhile
    case incompleteRecord
}

nonisolated enum LocalAgent {
    case missing
    case unreadable
    case recentRun(SavedSession)
    case saved(SavedSession)
}

nonisolated extension SessionStorage {
    /// Exists only while sync is on.
    var syncDirectory: URL {
        root.appending(path: ".Sync", directoryHint: .isDirectory)
    }

    private var deletionsDirectory: URL {
        syncDirectory.appending(path: "Deletions", directoryHint: .isDirectory)
    }

    private func deletionNote(for id: UUID) -> URL {
        deletionsDirectory.appending(path: id.uuidString)
    }

    /// Records that a person deleted an agent, and which training it had.
    ///
    /// A missing folder alone never deletes the copy in iCloud.
    func noteDeletion(of folder: SessionFolder) throws {
        guard syncDirectory.fileExists, let id = UUID(uuidString: folder.url.lastPathComponent)
        else { return }
        let session = try? librarySession(in: folder)
        guard session?.origin != .autosaved else { return }
        try FileManager.default.createDirectory(
            at: deletionsDirectory, withIntermediateDirectories: true)
        try Data((session?.trainingRevision ?? "").utf8).write(to: deletionNote(for: id))
    }

    func notedDeletions() -> Set<UUID> {
        let names = try? FileManager.default.contentsOfDirectory(atPath: deletionsDirectory.path)
        return Set((names ?? []).compactMap(UUID.init(uuidString:)))
    }

    func deletedRevision(of id: UUID) -> String? {
        try? String(contentsOf: deletionNote(for: id), encoding: .utf8)
    }

    func forgetDeletion(of id: UUID) {
        try? FileManager.default.removeItem(at: deletionNote(for: id))
    }

    func localAgent(_ id: UUID) -> LocalAgent {
        let folder = folder(for: id)
        guard folder.url.fileExists else { return .missing }
        guard let session = try? librarySession(in: folder) else { return .unreadable }
        return session.origin == .autosaved ? .recentRun(session) : .saved(session)
    }

    /// Copies what syncs into `directory`, so that later changes don't reach a running upload.
    func makePackage(for id: UUID, in directory: URL) throws -> (AgentVersion, AgentPackage) {
        let fm = FileManager.default
        let copy = SessionFolder(url: directory.appending(path: "agent", directoryHint: .isDirectory))
        try fm.createDirectory(at: copy.checkpoint, withIntermediateDirectories: true)
        let (version, hasVersions) = try changes.withLock { _ in
            let folder = folder(for: id)
            try convertIfNeeded(folder)
            let session = try librarySession(in: folder)
            try write(session, to: copy)
            if folder.history.fileExists {
                try fm.copyItem(at: folder.history, to: copy.history)
            }
            let files = try? fm.contentsOfDirectory(
                at: folder.checkpoint, includingPropertiesForKeys: nil)
            for file in files ?? [] where file.lastPathComponent != folder.replayData.lastPathComponent {
                try fm.copyItem(
                    at: file, to: copy.checkpoint.appending(path: file.lastPathComponent))
            }
            let hasVersions = try LearningVersions(savedIn: folder).copy(
                to: copy.versions, before: session.results.currentTimestep)
            return (session.version, hasVersions)
        }
        let archive = directory.appending(path: "checkpoint.archive")
        try writeArchive(from: copy.checkpoint, to: archive)
        let versions = directory.appending(path: "versions.archive")
        if hasVersions { try writeArchive(from: copy.versions, to: versions) }
        let package = AgentPackage(
            summary: try Data(contentsOf: copy.summary),
            history: copy.history.fileExists ? copy.history : nil, checkpoint: archive,
            versions: hasVersions ? versions : nil)
        return (version, package)
    }

    /// Puts an agent from iCloud in place of the one that has `expected` as its version.
    func install(
        _ package: AgentPackage, for id: UUID, name: String, renamedAt: Date?,
        replacing expected: AgentVersion?
    ) throws {
        try replaceFolder(for: id) { current in
            guard current.url.fileExists, let session = try? librarySession(in: current)
            else { return }
            guard session.version.matches(expected) else { throw SyncStorageError.changedMeanwhile }
        } prepare: { staged in
            let summary = summary(package.summary, renamed: name, at: renamedAt)
            try summary.write(to: staged.summary, options: .atomic)
            if let history = package.history {
                try FileManager.default.copyItem(at: history, to: staged.history)
            }
            if let checkpoint = package.checkpoint {
                try FileManager.default.createDirectory(
                    at: staged.checkpoint, withIntermediateDirectories: true)
                try extractArchive(at: checkpoint, to: staged.checkpoint)
            }
            if let versions = package.versions {
                try FileManager.default.createDirectory(
                    at: staged.versions, withIntermediateDirectories: true)
                try extractArchive(at: versions, to: staged.versions)
            }
            if let session = try? librarySession(in: staged) {
                add(RunCheckpoints(savedIn: folder(for: id)), of: session, to: staged)
            }
        }
    }

    /// Shows an agent that only a newer version of the app can open.
    func installPlaceholder(for id: UUID, name: String) throws {
        try replaceFolder(for: id) { staged in
            let details: [String: Any] = [
                "formatVersion": Int32.max, "id": id.uuidString, "name": name,
            ]
            try JSONSerialization.data(withJSONObject: details).write(to: staged.summary)
        }
    }

    func rename(_ id: UUID, to version: AgentVersion, replacing expected: AgentVersion) throws {
        _ = try update(id) {
            guard $0.version.matches(expected) else { throw SyncStorageError.changedMeanwhile }
            $0.name = version.name
            $0.renamedAt = version.renamedAt
        }
    }

    /// Renames an agent whose details only a newer version of the app understands.
    func renameUnreadable(_ id: UUID, to version: AgentVersion) throws {
        try changes.withLock { _ in
            let file = folder(for: id).summary
            guard file.fileExists else { return }
            try summary(Data(contentsOf: file), renamed: version.name, at: version.renamedAt)
                .write(to: file, options: .atomic)
        }
        reportChange()
    }

    /// Moves an agent to an entry of its own, replay data included.
    func moveAside(_ id: UUID, name: String) throws {
        try changes.withLock { _ in
            let folder = folder(for: id)
            try convertIfNeeded(folder)
            var session = try librarySession(in: folder)
            session.id = UUID()
            session.name = name
            session.renamedAt = .now
            let target = self.folder(for: session.id)
            try FileManager.default.moveItem(at: folder.url, to: target.url)
            try write(session, to: target)
        }
        reportChange()
    }

    /// Removes an agent that was deleted on another device, unless it changed here meanwhile.
    func removeSynced(_ id: UUID, expecting expected: AgentVersion?) throws {
        try changes.withLock { _ in
            let folder = folder(for: id)
            guard folder.url.fileExists else { return }
            if let session = try? librarySession(in: folder),
                session.trainingRevision != expected?.revision
            {
                throw SyncStorageError.changedMeanwhile
            }
            try FileManager.default.removeItem(at: folder.url)
        }
        reportChange()
    }

    private func summary(_ data: Data, renamed name: String, at renamedAt: Date?) -> Data {
        guard var details = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return data }
        details["name"] = name
        details["renamedAt"] = renamedAt?.formatted(.iso8601)
        return (try? JSONSerialization.data(withJSONObject: details, options: .sortedKeys)) ?? data
    }
}
