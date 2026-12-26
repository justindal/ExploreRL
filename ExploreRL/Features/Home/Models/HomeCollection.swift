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

    init(specs: [EnvSpec], sessions: [SavedSession]) {
        let goals = Dictionary(
            specs.map { ($0.id, $0.rewardThreshold) }, uniquingKeysWith: { first, _ in first })
        let titles = Dictionary(
            specs.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        var progress: [String: Progress] = [:]
        for session in sessions {
            guard let title = titles[session.environmentID] else { continue }
            let isSolved =
                if let goal = goals[session.environmentID] ?? nil,
                    let reward = session.trainingState.meanReward
                { reward >= goal } else { false }
            if isSolved {
                progress[title] = .solved
            } else if progress[title] == nil {
                progress[title] = .trained
            }
        }
        entries = specs.withoutVersionAliases.groupedByCategory.map {
            Entry(id: $0.id, title: $0.title, progress: progress[$0.title] ?? .untrained)
        }
    }
}
