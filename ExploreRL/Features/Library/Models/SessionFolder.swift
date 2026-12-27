import Foundation

nonisolated struct SessionFolder: Hashable, Sendable {
    let url: URL

    var summary: URL { url.appending(path: "summary.json") }
    var history: URL { url.appending(path: "history.bin") }
    var document: URL { url.appending(path: "session.json") }
    var checkpoint: URL { url.appending(path: "checkpoint", directoryHint: .isDirectory) }
    var versions: URL { url.appending(path: "versions", directoryHint: .isDirectory) }
    var checkpoints: URL { url.appending(path: "checkpoints", directoryHint: .isDirectory) }
    var optimizerState: URL { checkpoint.appending(path: "optimizer.safetensors") }
    var replayData: URL { checkpoint.appending(path: "replay_buffer", directoryHint: .isDirectory) }

    var hasSummary: Bool { summary.fileExists }
    var hasDocument: Bool { document.fileExists }
}

nonisolated extension URL {
    var fileExists: Bool { FileManager.default.fileExists(atPath: path) }
}
