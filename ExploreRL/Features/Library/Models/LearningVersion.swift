import Foundation

/// An agent as it was at an earlier point of its training.
nonisolated struct LearningVersion: Identifiable, Hashable, Sendable {
    let step: Int
    let checkpoint: URL

    var id: Int { step }

    static func list(in directory: URL) -> [LearningVersion] {
        let contents = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        return (contents ?? []).compactMap { url in
            Int(url.lastPathComponent).map { LearningVersion(step: $0, checkpoint: url) }
        }
        .sorted { $0.step < $1.step }
    }

    var size: Int {
        let files = try? FileManager.default.contentsOfDirectory(
            at: checkpoint, includingPropertiesForKeys: [.fileSizeKey])
        return (files ?? []).reduce(0) {
            $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }
}
