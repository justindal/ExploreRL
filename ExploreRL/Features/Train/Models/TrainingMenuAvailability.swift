nonisolated struct TrainingMenuAvailability: Equatable, Sendable {
    let canEvaluate: Bool
    let canSave: Bool
    let canLoad: Bool
    let canReset: Bool
    let canChangeLiveView: Bool
}
