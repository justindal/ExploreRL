import Foundation

/// The points of a training run at which the app keeps a version of the agent.
///
/// The finished agent is saved on its own, so it isn't one of them.
nonisolated struct LearningMilestones: Equatable, Sendable {
    static let maximumCount = 4
    static let spaceLimit = 45_000_000

    let steps: [Int]
    let count: Int

    /// Plans fewer versions for a large agent, so that all of them fit in one iCloud file.
    init(totalTimesteps: Int, versionSize: Int = 0) {
        count = min(Self.maximumCount, max(1, Self.spaceLimit / max(1, versionSize)))
        let fractions: [Double] =
            switch count {
            case 1: [0]
            case 2: [0, 0.5]
            case 3: [0, 0.1, 0.5]
            default: [0, 0.1, 0.25, 0.5]
            }
        steps = fractions.reduce(into: []) { steps, fraction in
            let step = Int(Double(max(0, totalTimesteps)) * fraction)
            if steps.last != step { steps.append(step) }
        }
    }

    /// Whether a version from `step` shows the last milestone better than `newest` does.
    func needsVersion(at step: Int, newest: Int?) -> Bool {
        guard let milestone = steps.last(where: { $0 <= step }) else { return false }
        guard let newest else { return true }
        return abs(step - milestone) < abs(newest - milestone)
    }

    func next(after step: Int) -> Int? {
        steps.first { $0 > step }
    }

    /// The versions to keep when there are more than fit.
    func selection(from versions: [Int]) -> Set<Int> {
        guard versions.count > count else { return Set(versions) }
        return steps.reduce(into: []) { kept, milestone in
            let nearest = versions.filter { !kept.contains($0) }
                .min { abs($0 - milestone) < abs($1 - milestone) }
            if let nearest { kept.insert(nearest) }
        }
    }
}
