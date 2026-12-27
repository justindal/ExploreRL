import Foundation

@Observable
final class TrainingEvaluationViewModel {
    let evaluation = EvaluateViewModel()
    private(set) var snapshot: TrainingSnapshot?
    private(set) var savedName: String?
    private(set) var errorMessage: String?
    private var isClosed = false
    private var train: TrainViewModel?

    func prepare(using train: TrainViewModel, id: String) async {
        guard snapshot == nil, !isClosed else { return }
        errorMessage = nil
        self.train = train
        do {
            var prepared = try await train.makeSnapshot(for: id)
            guard !isClosed, !Task.isCancelled else {
                train.storage.discard(prepared)
                return
            }
            prepared.session.name = train.runName(for: id)
            snapshot = prepared
        } catch is CancellationError {
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func suggestedName() -> String {
        SessionName.suggested(
            for: snapshot?.session.name ?? "",
            existing: train?.storage.listSessions().map(\.name) ?? [])
    }

    func save(name: String) throws {
        guard let snapshot, let train, savedName == nil, !isClosed else { return }
        savedName = try train.keep(snapshot, name: name).name
    }

    func close() async {
        isClosed = true
        await evaluation.finishEvaluation()
        if let snapshot { train?.storage.discard(snapshot) }
        snapshot = nil
        train = nil
    }
}
