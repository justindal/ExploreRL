import Foundation
import Synchronization

nonisolated extension SessionStorage {
    func save(
        _ session: SavedSession, history: TrainingHistory, checkpoint: URL,
        versions: LearningVersions? = nil, checkpoints: RunCheckpoints? = nil
    ) throws {
        try replaceFolder(for: session.id) { staged in
            try FileManager.default.copyItem(at: checkpoint, to: staged.checkpoint)
            add(versions, of: session, to: staged)
            add(checkpoints, of: session, to: staged)
            try write(history, to: staged)
            try write(session, to: staged)
        }
    }

    func rename(_ id: UUID, to name: String) throws -> SavedSession {
        try update(id) {
            $0.name = name
            $0.renamedAt = .now
        }
    }

    func update(
        _ id: UUID, _ change: (inout SavedSession) throws -> Void
    ) throws -> SavedSession {
        defer { reportChange() }
        return try changes.withLock { _ in
            let folder = folder(for: id)
            try convertIfNeeded(folder)
            var session = try librarySession(in: folder)
            try change(&session)
            session.modifiedAt = .now
            try write(session, to: folder)
            return session
        }
    }

    /// Swaps in a complete new folder for an agent, or leaves the old one untouched.
    ///
    /// `check` sees the folder that is about to be replaced. Nothing changes when it throws.
    func replaceFolder(
        for id: UUID, check: (SessionFolder) throws -> Void = { _ in },
        prepare: (SessionFolder) throws -> Void
    ) throws {
        try withStagingDirectory { url in
            let staged = SessionFolder(url: url.appending(path: "agent", directoryHint: .isDirectory))
            let fm = FileManager.default
            try fm.createDirectory(at: staged.url, withIntermediateDirectories: true)
            try prepare(staged)
            excludeLargeDataFromBackup(in: staged)

            try changes.withLock { _ in
                try check(folder(for: id))
                let target = folder(for: id).url
                try fm.createDirectory(at: sessionsDirectory, withIntermediateDirectories: true)
                if target.fileExists {
                    _ = try fm.replaceItemAt(
                        target, withItemAt: staged.url, options: .usingNewMetadataOnly)
                } else {
                    try fm.moveItem(at: staged.url, to: target)
                }
            }
        }
        reportChange()
    }

    /// Adds the versions from before the agent's own step. The agent is worth saving without them.
    func add(_ versions: LearningVersions?, of session: SavedSession, to folder: SessionFolder) {
        _ = try? versions?.copy(to: folder.versions, before: session.results.currentTimestep)
    }

    /// Adds the checkpoints up to the agent's own step. The agent is worth saving without them.
    func add(_ checkpoints: RunCheckpoints?, of session: SavedSession, to folder: SessionFolder) {
        try? checkpoints?.copy(to: folder.checkpoints, through: session.results.currentTimestep)
    }

    func write(_ session: SavedSession, to folder: SessionFolder) throws {
        try encode(session, to: folder.summary)
    }

    func write(_ history: TrainingHistory, to folder: SessionFolder) throws {
        try history.encoded().write(to: folder.history, options: .atomic)
    }

    func write(_ document: SessionDocument, to folder: SessionFolder) throws {
        try encode(document, to: folder.document)
    }

    func excludeLargeDataFromBackup(in folder: SessionFolder) {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        for var url in [folder.replayData, folder.checkpoints] where url.fileExists {
            try? url.setResourceValues(values)
        }
    }

    private func encode(_ value: some Encodable, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(value).write(to: url, options: .atomic)
    }
}
