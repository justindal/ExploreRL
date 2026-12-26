struct HomeLesson: Identifiable, Equatable {
    let item: ExploreItem
    let reason: String

    var id: String { item.id }

    static func picks(for latest: SavedSession?, titles: [String: String]) -> [HomeLesson] {
        var lessons: [HomeLesson] = []
        if let latest {
            let algorithm = latest.algorithmType.lesson
            let title = titles[latest.environmentID] ?? latest.environmentID
            lessons.append(HomeLesson(item: algorithm, reason: "It trained your \(title) agent"))
            if let related = algorithm.relatedItems.first(where: { $0.environmentKind == nil }) {
                lessons.append(
                    HomeLesson(item: related, reason: "Good to read after \(algorithm.title)"))
            }
        }
        for item in [ExploreItem.rlLoop, .returns, .exploration]
        where lessons.count < 4 && !lessons.contains(where: { $0.item == item }) {
            lessons.append(HomeLesson(item: item, reason: item.subtitle))
        }
        return lessons
    }
}

extension AlgorithmType {
    fileprivate var lesson: ExploreItem {
        switch self {
        case .qLearning: .qLearning
        case .sarsa: .sarsa
        case .dqn: .dqn
        case .ppo: .ppo
        case .sac: .sac
        case .td3: .td3
        }
    }
}
