import Foundation
import Synchronization

nonisolated enum RecentRunError: LocalizedError {
    case alreadyKept
    case agentMissing
    case agentChanged

    var errorDescription: String? {
        switch self {
        case .alreadyKept: "This run is already a saved agent."
        case .agentMissing: "The saved agent no longer exists. Keep this run as a new one instead."
        case .agentChanged:
            "The saved agent has new training from another device. Keep this run as a new agent instead."
        }
    }
}

nonisolated extension SessionStorage {
    static let recentRunLimit = 10
    static let replayDataLimit = 2

    func agent(withID id: UUID) -> SavedSession? {
        try? librarySession(in: folder(for: id))
    }

    /// Every saved agent, plus the recent run with `id` when there is one.
    func opponents(including id: UUID?) -> [SavedSession] {
        let listing = listing()
        return listing.sessions + listing.recentRuns.filter { $0.id == id }
    }

    /// Replaces a run's entry with its newest state and moves `checkpoint` into it.
    ///
    /// Throws ``RecentRunError/alreadyKept`` and changes nothing when the run is now a saved agent.
    @concurrent
    func saveRun(
        _ session: SavedSession, history: TrainingHistory, checkpoint: URL,
        versions: LearningVersions? = nil, checkpoints: RunCheckpoints? = nil,
        protecting: Set<UUID>
    ) async throws {
        var session = session
        session.origin = .autosaved
        try replaceFolder(for: session.id) { current in
            guard current.url.fileExists, let entry = try? librarySession(in: current) else { return }
            guard entry.origin == .autosaved else { throw RecentRunError.alreadyKept }
        } prepare: { staged in
            try FileManager.default.moveItem(at: checkpoint, to: staged.checkpoint)
            add(versions, of: session, to: staged)
            add(checkpoints, of: session, to: staged)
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
            $0.renamedAt = $0.savedAt
            $0.revision = SavedSession.newRevision()
        }
    }

    /// Replaces an agent's contents with a run's and then removes the run's entry.
    func updateAgent(_ agentID: UUID, from run: SavedSession) throws -> SavedSession {
        let folder = folder(for: run.id)
        let updated = try updateAgent(
            agentID, with: librarySession(in: folder), history: history(in: folder),
            checkpoint: folder.checkpoint, versions: LearningVersions(savedIn: folder),
            checkpoints: RunCheckpoints(savedIn: folder))
        try? delete(folder)
        return updated
    }

    func updateAgent(
        _ agentID: UUID, with run: SavedSession, history: TrainingHistory, checkpoint: URL,
        versions: LearningVersions? = nil, checkpoints: RunCheckpoints? = nil
    ) throws -> SavedSession {
        guard let agent = agent(withID: agentID), agent.origin != .autosaved else {
            throw RecentRunError.agentMissing
        }
        try checkStart(of: run, from: agent)
        var updated = run
        updated.id = agentID
        updated.name = agent.name
        updated.savedAt = agent.savedAt
        updated.modifiedAt = .now
        updated.parentID = agent.parentID
        updated.origin = agent.origin
        updated.parentRevision = agent.parentRevision
        updated.renamedAt = agent.renamedAt
        updated.revision = SavedSession.newRevision()
        updated.updatedFromRun = run.id
        try replaceFolder(for: agentID) { current in
            guard current.url.fileExists else { throw RecentRunError.agentMissing }
            try checkStart(of: run, from: librarySession(in: current))
        } prepare: { staged in
            try FileManager.default.copyItem(at: checkpoint, to: staged.checkpoint)
            add(versions, of: updated, to: staged)
            add(checkpoints, of: updated, to: staged)
            try write(history, to: staged)
            try write(updated, to: staged)
        }
        return updated
    }

    /// Makes sure that updating `agent` doesn't replace training that `run` never had.
    private func checkStart(of run: SavedSession, from agent: SavedSession) throws {
        guard run.parentID == agent.id, let start = run.parentRevision else { return }
        guard start == agent.trainingRevision || agent.updatedFromRun == run.id else {
            throw RecentRunError.agentChanged
        }
    }

    /// Removes the oldest runs, and the replay data of all but the newest ones.
    ///
    /// Protected runs lose nothing.
    func pruneRecentRuns(protecting: Set<UUID>) {
        let runs = listing().recentRuns
        for run in runs.dropFirst(Self.recentRunLimit) where !protecting.contains(run.id) {
            changeRecentRun(run.id) { try? FileManager.default.removeItem(at: $0.url) }
        }
        for run in runs.prefix(Self.recentRunLimit).dropFirst(Self.replayDataLimit)
        where !protecting.contains(run.id) {
            changeRecentRun(run.id, removeReplayData)
        }
    }

    private func changeRecentRun(_ id: UUID, _ change: (SessionFolder) -> Void) {
        changes.withLock { _ in
            let folder = folder(for: id)
            guard (try? librarySession(in: folder))?.origin == .autosaved else { return }
            change(folder)
        }
    }

    private func removeReplayData(from folder: SessionFolder) {
        guard folder.replayData.fileExists else { return }
        try? withStagingDirectory { staged in
            try FileManager.default.moveItem(
                at: folder.replayData, to: staged.appending(path: "replay_buffer"))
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
