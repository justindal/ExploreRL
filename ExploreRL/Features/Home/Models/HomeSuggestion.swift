import Gymnazo

enum HomeSuggestion {
    private static let path = [
        "CartPole", "FrozenLake", "MountainCar", "Taxi", "LunarLander", "FlappyBird", "CarRacing",
    ]

    static func next(in specs: [EnvSpec], excluding environmentIDs: Set<String>) -> EnvSpec? {
        let usedTitles = Set(specs.filter { environmentIDs.contains($0.id) }.map(\.title))
        let candidates = specs.withoutVersionAliases.filter { !usedTitles.contains($0.title) }
        return path.lazy.compactMap { id in
            candidates.first { $0.id == id || $0.id.hasPrefix("\(id)-v") }
        }.first ?? candidates.first
    }
}
