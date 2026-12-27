import Foundation

extension SessionStorage {
    func snapshotDirectory(for id: UUID) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("ExploreRL-TrainingSnapshots", isDirectory: true)
            .appendingPathComponent(id.uuidString, isDirectory: true)
    }

    func discard(_ snapshot: TrainingSnapshot) {
        try? FileManager.default.removeItem(at: snapshot.directory)
    }

    func saveSnapshot(
        _ snapshot: TrainingSnapshot, name: String, id: UUID = UUID(),
        origin: SessionOrigin = .saved
    ) throws -> SavedSession {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw TrainError.invalidConfiguration("Enter a session name.") }
        var session = snapshot.session
        session.id = id
        session.name = name
        session.savedAt = .now
        session.modifiedAt = session.savedAt
        session.origin = origin
        session.revision = SavedSession.newRevision()
        session.renamedAt = session.savedAt
        try save(
            session, history: snapshot.history, checkpoint: snapshot.checkpointDirectory,
            versions: snapshot.versions, checkpoints: snapshot.checkpoints)
        invalidateExportCache()
        return session
    }
}
