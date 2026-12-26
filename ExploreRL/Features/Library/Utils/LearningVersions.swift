import Foundation
import Synchronization

/// The earlier versions of one agent.
///
/// A training run keeps its versions in a temporary directory until they are saved with the agent.
nonisolated final class LearningVersions: Sendable {
    private let directory: URL
    private let isTemporary: Bool
    private let files = Mutex(())

    init(temporaryDirectory: URL) {
        directory = temporaryDirectory
        isTemporary = true
    }

    init(savedIn folder: SessionFolder) {
        directory = folder.versions
        isTemporary = false
    }

    deinit {
        if isTemporary { try? FileManager.default.removeItem(at: directory) }
    }

    var steps: [Int] {
        files.withLock { _ in LearningVersion.list(in: directory).map(\.step) }
    }

    /// The first step from `step` on at which ``capture(at:totalTimesteps:save:)`` has work to do.
    func nextCapture(from step: Int, totalTimesteps: Int) -> Int? {
        files.withLock { _ in
            let milestones = milestones(totalTimesteps: totalTimesteps)
            let newest = LearningVersion.list(in: directory).last?.step
            return milestones.needsVersion(at: step, newest: newest)
                ? step : milestones.next(after: step)
        }
    }

    func capture(at step: Int, totalTimesteps: Int, save: (URL) throws -> Void) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let staged = SessionFolder(url: directory.appending(path: ".\(UUID().uuidString)"))
        defer { try? fm.removeItem(at: staged.url) }
        try fm.createDirectory(at: staged.url, withIntermediateDirectories: true)
        try save(staged.checkpoint)
        try? fm.removeItem(at: staged.optimizerState)

        try files.withLock { _ in
            let target = directory.appending(path: String(step), directoryHint: .isDirectory)
            if target.fileExists { try fm.removeItem(at: target) }
            try fm.moveItem(at: staged.checkpoint, to: target)
            let versions = LearningVersion.list(in: directory)
            let kept = milestones(totalTimesteps: totalTimesteps)
                .selection(from: versions.map(\.step))
            for version in versions where !kept.contains(version.step) {
                try fm.removeItem(at: version.checkpoint)
            }
        }
    }

    /// Copies the versions from before `step`, or nothing when one of them can't be copied.
    ///
    /// Returns whether there were any.
    @discardableResult
    func copy(to destination: URL, before step: Int) throws -> Bool {
        try files.withLock { _ in
            let versions = LearningVersion.list(in: directory).filter { $0.step < step }
            guard !versions.isEmpty else { return false }
            let fm = FileManager.default
            do {
                try fm.createDirectory(at: destination, withIntermediateDirectories: true)
                for version in versions {
                    try fm.copyItem(
                        at: version.checkpoint,
                        to: destination.appending(path: String(version.step)))
                }
            } catch {
                try? fm.removeItem(at: destination)
                throw error
            }
            return true
        }
    }

    /// Starts from the versions of a saved agent.
    func replace(with saved: LearningVersions, before step: Int) {
        try? FileManager.default.removeItem(at: directory)
        _ = try? saved.copy(to: directory, before: step)
    }

    private func milestones(totalTimesteps: Int) -> LearningMilestones {
        let size = LearningVersion.list(in: directory).map(\.size).max() ?? 0
        return LearningMilestones(totalTimesteps: totalTimesteps, versionSize: size)
    }
}
