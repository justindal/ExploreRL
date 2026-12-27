import Foundation

@Observable
final class SessionDetailViewModel {
    private(set) var history = TrainingHistory()
    private(set) var chartsError: String?
    private(set) var lacksReplayData = false
    private(set) var canBeWatched = false
    private(set) var checkpoints: [RunCheckpoint] = []
    private let storage: SessionStorage

    init(storage: SessionStorage = .shared) {
        self.storage = storage
    }

    func load(_ session: SavedSession) {
        lacksReplayData =
            session.algorithmType.usesReplayData
            && !storage.folder(for: session.id).replayData.fileExists
        canBeWatched = session.canBeWatched(in: storage)
        checkpoints = RunCheckpoints(savedIn: storage.folder(for: session.id)).list
        do {
            history = try storage.history(in: storage.folder(for: session.id))
            chartsError = nil
        } catch {
            history = TrainingHistory()
            chartsError = SessionReadError.damagedCharts.localizedDescription
        }
    }
}
