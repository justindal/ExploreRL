import Gymnazo

struct HomeCollection: Equatable {
    enum Progress { case untrained, trained, solved }

    struct Entry: Identifiable, Equatable {
        let id: String
        let title: String
        let progress: Progress
    }

    let entries: [Entry]

    var trainedCount: Int { entries.count { $0.progress != .untrained } }
    var solvedCount: Int { entries.count { $0.progress == .solved } }

    var summary: String {
        let trained = "\(trainedCount) of \(entries.count) trained"
        return solvedCount > 0 ? "\(trained), \(solvedCount) solved" : trained
    }

    init(specs: [EnvSpec], sessions: [SavedSession]) {
        let specsByID = Dictionary(specs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var trained: Set<String> = []
        var solved: Set<String> = []
        for session in sessions {
            guard let spec = specsByID[session.environmentID] else { continue }
            trained.insert(spec.title)
            if let goal = spec.rewardThreshold, let reward = session.trainingState.meanReward,
                reward >= goal
            {
                solved.insert(spec.title)
            }
        }
        entries = specs.withoutVersionAliases.groupedByCategory.map { spec in
            let progress: Progress =
                solved.contains(spec.title)
                ? .solved : trained.contains(spec.title) ? .trained : .untrained
            return Entry(id: spec.id, title: spec.title, progress: progress)
        }
    }
}
