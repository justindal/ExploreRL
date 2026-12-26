enum FirstEnvironment: String, CaseIterable, Identifiable {
    case cartPole = "CartPole"
    case frozenLake = "FrozenLake"
    case lunarLander = "LunarLander"

    var id: String { rawValue }

    var poster: EnvironmentPoster { EnvironmentPoster(environmentID: rawValue) }

    var title: String {
        switch self {
        case .cartPole: "Cart Pole"
        case .frozenLake: "Frozen Lake"
        case .lunarLander: "Lunar Lander"
        }
    }

    var detail: String {
        switch self {
        case .cartPole: "Balance a pole on a moving cart."
        case .frozenLake: "Cross the ice without falling in."
        case .lunarLander: "Touch down gently between the flags."
        }
    }

    var isRecommended: Bool { self == .cartPole }
}
