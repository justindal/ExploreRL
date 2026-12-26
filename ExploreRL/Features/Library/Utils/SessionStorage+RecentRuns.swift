import Foundation
import Synchronization

nonisolated enum RecentRunError: LocalizedError {
    case alreadyKept
    case agentMissing

    var errorDescription: String? {
        switch self {
        case .alreadyKept: "This run is already a saved agent."
        case .agentMissing: "The saved agent no longer exists. Keep this run as a new one instead."
        }
    }
}

nonisolated extension SessionStorage {
    static let recentRunLimit = 10

    func agent(withID id: UUID) -> SavedSession? {
        try? librarySession(in: folder(for: id))
    }

    /// Replaces a run's entry with its newest state and moves `checkpoint` into it.
    ///
    /// Throws ``RecentRunError/alreadyKept`` and changes nothing when the run is now a saved agent.
    @concurrent
    func saveRun(
        _ session: SavedSession, history: TrainingHistory, checkpoint: URL, protecting: Set<UUID>
    ) async throws {
        var session = session
        session.origin = .autosaved
        try replaceFolder(for: session.id) { current in
            guard current.url.fileExists, let entry = try? librarySession(in: current) else { return }
            guard entry.origin == .autosaved else { throw RecentRunError.alreadyKept }
        } prepare: { staged in
            try FileManager.default.moveItem(at: checkpoint, to: staged.checkpoint)
            try write(history, to: staged)
            try write(session, to: staged)
        }
        pruneRecentRuns(protecting: protecting.union([session.id]))
    }

    func keepRun(_ id: UUID, as name: String) throws -> SavedSession {
        try update(id) {
            $0.name = name
            $0.origin = .saved
            $0.savedAt = .now
        }
    }

    /// Replaces an agent's contents with a run's and then removes the run's entry.
    func updateAgent(_ agentID: UUID, from run: SavedSession) throws -> SavedSession {
        let folder = folder(for: run.id)
        let updated = try updateAgent(
            agentID, with: librarySession(in: folder), history: history(in: folder),
            checkpoint: folder.checkpoint)
        try? delete(folder)
        return updated
    }

    func updateAgent(
        _ agentID: UUID, with run: SavedSession, history: TrainingHistory, checkpoint: URL
    ) throws -> SavedSession {
        guard let agent = agent(withID: agentID), agent.origin != .autosaved else {
            throw RecentRunError.agentMissing
        }
        var updated = run
        updated.id = agentID
        updated.name = agent.name
        updated.savedAt = agent.savedAt
        updated.modifiedAt = .now
        updated.parentID = agent.parentID
        updated.origin = agent.origin
        try replaceFolder(for: agentID) { current in
            guard current.url.fileExists else { throw RecentRunError.agentMissing }
        } prepare: { staged in
            try FileManager.default.copyItem(at: checkpoint, to: staged.checkpoint)
            try write(history, to: staged)
            try write(updated, to: staged)
        }
        return updated
    }

    func pruneRecentRuns(protecting: Set<UUID>) {
        for run in listing().recentRuns.dropFirst(Self.recentRunLimit)
        where !protecting.contains(run.id) {
            changes.withLock { _ in
                let folder = folder(for: run.id)
                guard (try? librarySession(in: folder))?.origin == .autosaved else { return }
                try? FileManager.default.removeItem(at: folder.url)
            }
        }
    }
}

nonisolated extension SessionStorage {
    /// Whether a save failed because the device has no room left.
    func isFull(after error: any Error) -> Bool {
        if (error as? CocoaError)?.code == .fileWriteOutOfSpace { return true }
        let volume = root.deletingLastPathComponent()
        guard
            let free = try? volume.resourceValues(forKeys: [.volumeAvailableCapacityKey])
                .volumeAvailableCapacity
        else { return false }
        return free < 20_000_000
    }
}
