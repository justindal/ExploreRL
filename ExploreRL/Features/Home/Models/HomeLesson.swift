struct HomeLesson: Identifiable, Equatable {
    let item: ExploreItem
    let reason: String

    var id: String { item.id }

    static func picks(for sessions: [SavedSession], title: (String) -> String) -> [HomeLesson] {
        var lessons: [HomeLesson] = []
        if let latest = sessions.first {
            let item = latest.algorithmType.lesson
            lessons.append(
                HomeLesson(item: item, reason: "It trained your \(title(latest.environmentID)) agent"))
            if let related = item.relatedItems.first(where: { $0.environmentKind == nil && $0 != item }) {
                lessons.append(HomeLesson(item: related, reason: "Good to read after \(item.title)"))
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
