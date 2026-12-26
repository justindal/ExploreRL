import Foundation

@testable import ExploreRL

final class SessionStorageFixture {
    let root: URL
    let storage: SessionStorage

    init() {
        root = FileManager.default.temporaryDirectory
            .appending(path: "SessionStorageTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        storage = SessionStorage(root: root)
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    static func oldSessionFile() throws -> Data {
        let url = Bundle(for: SessionStorageFixture.self)
            .url(forResource: "saved-session-v3", withExtension: "json")
        return try Data(contentsOf: url!)
    }

    static func session(id: UUID = UUID(), name: String = "Cart Pole") -> SavedSession {
        var config = TrainingConfig()
        config.algorithm = .dqn
        config.totalTimesteps = 50_000
        config.dqn.netArch = [128, 128]
        config.dqn.dueling = true
        var results = state.results
        results.statusMessage = "Paused"
        return SavedSession(
            id: id, name: name, environmentID: "CartPole", algorithmType: .dqn,
            trainingConfig: config, results: results,
            envSettings: ["seed": .string("7"), "gravity": .float(9.8), "size": .int(4)],
            savedAt: Date(timeIntervalSince1970: 1_797_000_000),
            modifiedAt: Date(timeIntervalSince1970: 1_797_000_600),
            environmentVersion: 1, observationVersion: 5, activeTrainingSeconds: 312.5, timingStartTimestep: 100,
            appVersion: "4.0", gymnazoVersion: "0.19.0", parentID: UUID(), origin: .downloaded)
    }

    static let state: TrainingState = {
        var state = TrainingState()
        state.explorationRate = 0.4
        for index in 1...150 {
            state.recordEpisode(
                reward: Double(index) / 3, length: index, timestep: index * 40)
            state.recordTrainMetrics(["loss": 1 / Double(index)], timestep: index * 40)
        }
        state.currentTimestep = 6_000
        state.status = .paused
        state.renderVersion = 3
        return state
    }()

    @discardableResult
    func addOldAgent(id: UUID = UUID(), details: Data? = nil) throws -> SessionFolder {
        let folder = storage.folder(for: id)
        try addCheckpoint(to: folder.checkpoint)
        try (details ?? Self.oldSessionFile()).write(to: folder.document)
        return folder
    }

    @discardableResult
    func addAgent(
        _ session: SavedSession = session(), versions steps: [Int] = []
    ) throws -> SessionFolder {
        let checkpoint = root.appending(path: UUID().uuidString)
        try addCheckpoint(to: checkpoint)
        defer { try? FileManager.default.removeItem(at: checkpoint) }
        try storage.save(
            session, history: Self.state.history, checkpoint: checkpoint,
            versions: versions(at: steps))
        return storage.folder(for: session.id)
    }

    func addCheckpoint(to url: URL, weights: String = "weights") throws {
        let replay = url.appending(path: "replay_buffer", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: replay, withIntermediateDirectories: true)
        try Data(weights.utf8).write(to: url.appending(path: "policy.safetensors"))
        try Data("replay".utf8).write(to: replay.appending(path: "rewards.safetensors"))
    }

    func versions(at steps: [Int], totalTimesteps: Int = 6_000) throws -> LearningVersions {
        let versions = storage.makeLearningVersions()
        for step in steps {
            try versions.capture(at: step, totalTimesteps: totalTimesteps) {
                try addCheckpoint(to: $0, weights: "step \(step)")
                try FileManager.default.removeItem(at: $0.appending(path: "replay_buffer"))
                try Data("optimizer".utf8).write(to: $0.appending(path: "optimizer.safetensors"))
            }
        }
        return versions
    }

    func contents(of directory: URL) throws -> [String: Data] {
        var files: [String: Data] = [:]
        for path in try FileManager.default.subpathsOfDirectory(atPath: directory.path) {
            files[path] = try? Data(contentsOf: directory.appending(path: path))
        }
        return files
    }

    func isExcludedFromBackup(_ url: URL) throws -> Bool {
        let fresh = URL(filePath: url.path)
        return try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
            ?? false
    }
}
