import Foundation
import Synchronization

nonisolated extension SessionStorage {
    @concurrent
    func prepareForLaunch() async {
        removeLeftoverStaging()
        convertSavedSessions()
    }

    func convertSavedSessions() {
        for folder in savedFolders() {
            autoreleasepool {
                try? changes.withLock { _ in try convertIfNeeded(folder) }
            }
        }
    }

    func convertIfNeeded(_ folder: SessionFolder) throws {
        guard !folder.hasSummary, folder.hasDocument else { return }
        let original = try document(in: folder)
        do {
            try write(original.history, to: folder)
            guard try TrainingHistory(data: Data(contentsOf: folder.history)) == original.history
            else { throw SessionReadError.damagedCharts }
            excludeReplayDataFromBackup(in: folder)
            try write(original.session, to: folder)
        } catch {
            try? FileManager.default.removeItem(at: folder.history)
            throw error
        }
    }
}
