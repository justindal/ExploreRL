import Foundation

@Observable
final class SessionDetailViewModel {
    private(set) var history = TrainingHistory()
    private(set) var chartsError: String?
    private let storage: SessionStorage

    init(storage: SessionStorage = .shared) {
        self.storage = storage
    }

    func load(_ session: SavedSession) {
        do {
            history = try storage.history(in: storage.folder(for: session.id))
            chartsError = nil
        } catch {
            history = TrainingHistory()
            chartsError = SessionReadError.damagedCharts.localizedDescription
        }
    }
}
