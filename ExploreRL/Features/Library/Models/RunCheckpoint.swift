import Foundation

/// An earlier point of a run that training can continue from.
nonisolated struct RunCheckpoint: Identifiable, Hashable, Sendable {
    struct Details: Codable, Hashable, Sendable {
        var episodeCount: Int
        var averageReward: Double?
        var trainingSeconds: TimeInterval
        var isScheduled: Bool
    }

    /// An average over fewer episodes is mostly luck.
    static let minimumEpisodes = 20

    let step: Int
    let directory: URL
    let details: Details

    var id: Int { step }

    var checkpoint: URL { SessionFolder(url: directory).checkpoint }

    /// The average reward, if it is steady enough to compare checkpoints by.
    var score: Double? {
        details.episodeCount >= Self.minimumEpisodes ? details.averageReward : nil
    }

    static func detailsFile(in directory: URL) -> URL { directory.appending(path: "details.json") }

    static func list(in directory: URL) -> [RunCheckpoint] {
        let contents = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        return (contents ?? []).compactMap { url in
            guard let step = Int(url.lastPathComponent),
                let data = try? Data(contentsOf: detailsFile(in: url)),
                let details = try? JSONDecoder().decode(Details.self, from: data)
            else { return nil }
            return RunCheckpoint(step: step, directory: url, details: details)
        }
        .sorted { $0.step < $1.step }
    }
}

nonisolated extension [RunCheckpoint] {
    func nearest(to step: Int) -> RunCheckpoint? {
        self.min { abs($0.step - step) < abs($1.step - step) }
    }

    var best: RunCheckpoint? {
        reduce(nil) { best, checkpoint in
            guard let score = checkpoint.score else { return best }
            guard let bestScore = best?.score else { return checkpoint }
            return score > bestScore ? checkpoint : best
        }
    }

    /// The checkpoints to remove so that `limit` remain, spread over the run.
    ///
    /// The best and the newest one always stay.
    func surplus(limit: Int) -> [RunCheckpoint] {
        var kept = self
        var surplus: [RunCheckpoint] = []
        let best = best?.step
        while kept.count > Swift.max(2, limit) {
            let candidates = kept.indices.dropLast().filter { kept[$0].step != best }
            let gap = { (index: Int) in
                kept[index + 1].step - (index == 0 ? 0 : kept[index - 1].step)
            }
            guard let index = candidates.min(by: { gap($0) < gap($1) }) else { break }
            surplus.append(kept.remove(at: index))
        }
        return surplus
    }
}
