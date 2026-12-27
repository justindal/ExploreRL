import Foundation

extension LibraryViewModel {
    func filteredRecentRuns(matching query: String) -> [SavedSession] {
        filter(recentRuns, matching: query)
    }

    /// The saved agent a run continued from, if it still exists.
    func parent(of run: SavedSession) -> SavedSession? {
        sessions.first { $0.id == run.parentID }
    }

    func keep(_ run: SavedSession, as name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            recentRunError = "Session name cannot be empty."
            return
        }
        change { _ = try storage.keepRun(run.id, as: name) }
    }

    @discardableResult
    func update(_ agent: SavedSession, from run: SavedSession) -> Bool {
        change { _ = try storage.updateAgent(agent.id, from: run) }
    }

    func saveCheckpoint(
        _ checkpoint: RunCheckpoint, of session: SavedSession, as name: String
    ) throws {
        _ = try storage.saveCheckpoint(checkpoint, of: session, name: name)
        loadSessions()
    }

    @discardableResult
    private func change(_ body: () throws -> Void) -> Bool {
        defer {
            storage.invalidateExportCache()
            loadSessions()
        }
        do {
            try body()
            return true
        } catch {
            recentRunError = error.localizedDescription
            return false
        }
    }
}
