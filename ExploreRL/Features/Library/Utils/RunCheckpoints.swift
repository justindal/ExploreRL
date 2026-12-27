import Foundation
import Synchronization

/// The checkpoints of one run.
///
/// A training run keeps them in a temporary directory until they are saved with the agent.
nonisolated final class RunCheckpoints: Sendable {
    static let spaceLimit = 100_000_000

    struct Plan: Equatable, Sendable {
        let interval: Int
        let limit: Int

        init(interval: Int, limit: Int) {
            self.interval = interval
            self.limit = limit
        }

        init?(_ settings: CheckpointSettings, totalTimesteps: Int) {
            guard settings.isOn else { return nil }
            self.init(
                interval: settings.interval(totalTimesteps: totalTimesteps),
                limit: settings.count + 1)
        }

        /// How often to look for a new best average between two scheduled checkpoints.
        var bestInterval: Int { max(1, interval / 5) }
    }

    enum Occasion: Equatable {
        case scheduled
        case newBest
    }

    private struct Schedule {
        var plan: Plan?
        var checkedStep = 0
        var bestScore: Double?
    }

    private let directory: URL
    private let isTemporary: Bool
    private let files = Mutex(())
    private let schedule = Mutex(Schedule())

    init(temporaryDirectory: URL) {
        directory = temporaryDirectory
        isTemporary = true
    }

    init(savedIn folder: SessionFolder) {
        directory = folder.checkpoints
        isTemporary = false
    }

    deinit {
        if isTemporary { try? FileManager.default.removeItem(at: directory) }
    }

    var list: [RunCheckpoint] {
        files.withLock { _ in RunCheckpoint.list(in: directory) }
    }

    /// Sets when to save from `step` on, or stops saving when `plan` is `nil`.
    func follow(_ plan: Plan?, from step: Int) {
        let bestScore = list.best?.score
        schedule.withLock {
            guard $0.plan != plan else { return }
            $0 = Schedule(plan: plan, checkedStep: step, bestScore: bestScore)
        }
    }

    /// Whether the run needs a checkpoint at `step`. Each step is answered once.
    func occasion(at step: Int, score: () -> Double?) -> Occasion? {
        schedule.withLock { schedule in
            guard let plan = schedule.plan, step > schedule.checkedStep else { return nil }
            let checkedStep = schedule.checkedStep
            let passes = { (interval: Int) in step / interval > checkedStep / interval }
            let isScheduled = passes(plan.interval)
            guard isScheduled || passes(plan.bestInterval) else { return nil }
            schedule.checkedStep = step
            let score = score()
            let isBest = score.map { $0 > schedule.bestScore ?? -.infinity } ?? false
            if isBest { schedule.bestScore = score }
            return isScheduled ? .scheduled : isBest ? .newBest : nil
        }
    }

    func save(at step: Int, details: RunCheckpoint.Details, save: (URL) throws -> Void) throws {
        let limit = schedule.withLock { $0.plan?.limit } ?? .max
        let fm = FileManager.default
        let staged = directory.appending(
            path: ".\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? fm.removeItem(at: staged) }
        try fm.createDirectory(at: staged, withIntermediateDirectories: true)
        try save(SessionFolder(url: staged).checkpoint)
        try JSONEncoder().encode(details).write(to: RunCheckpoint.detailsFile(in: staged))

        try files.withLock { _ in
            let target = directory.appending(path: String(step), directoryHint: .isDirectory)
            if target.fileExists { try fm.removeItem(at: target) }
            try fm.moveItem(at: staged, to: target)
            try removeSurplus(limit: min(limit, Self.spaceLimit / max(1, size(of: target))))
        }
    }

    private func removeSurplus(limit: Int) throws {
        var checkpoints = RunCheckpoint.list(in: directory)
        let best = checkpoints.best?.step
        let outdated = checkpoints.filter { !$0.details.isScheduled && $0.step != best }
        checkpoints.removeAll { outdated.contains($0) }
        for checkpoint in outdated + checkpoints.surplus(limit: limit) {
            try FileManager.default.removeItem(at: checkpoint.directory)
        }
    }

    private func size(of checkpoint: URL) -> Int {
        let files = FileManager.default.enumerator(
            at: checkpoint, includingPropertiesForKeys: [.fileSizeKey])
        return (files?.allObjects ?? []).reduce(0) { size, file in
            let values = try? (file as? URL)?.resourceValues(forKeys: [.fileSizeKey])
            return size + (values?.fileSize ?? 0)
        }
    }

    /// Copies the checkpoints up to `step`, or nothing when one of them can't be copied.
    func copy(to destination: URL, through step: Int) throws {
        try files.withLock { _ in
            let checkpoints = RunCheckpoint.list(in: directory).filter { $0.step <= step }
            guard !checkpoints.isEmpty else { return }
            let fm = FileManager.default
            do {
                try fm.createDirectory(at: destination, withIntermediateDirectories: true)
                for checkpoint in checkpoints {
                    try fm.copyItem(
                        at: checkpoint.directory,
                        to: destination.appending(path: String(checkpoint.step)))
                }
            } catch {
                try? fm.removeItem(at: destination)
                throw error
            }
        }
    }

    /// Starts from the checkpoints of another run.
    func replace(with other: RunCheckpoints, through step: Int) {
        try? FileManager.default.removeItem(at: directory)
        try? other.copy(to: directory, through: step)
    }
}
