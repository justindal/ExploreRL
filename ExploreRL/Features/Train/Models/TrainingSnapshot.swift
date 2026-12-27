import Foundation

struct TrainingSnapshot: Identifiable {
    var session: SavedSession
    let history: TrainingHistory
    let directory: URL
    var versions: LearningVersions?
    var checkpoints: RunCheckpoints?

    var id: UUID { session.id }
    var checkpointDirectory: URL { directory.appendingPathComponent("checkpoint", isDirectory: true) }
}
