enum OnboardingResult: Equatable {
    case home
    case environments
    case open(String)
    case train(String)

    static func picking(_ id: String, status: TrainingStatus, policy: TrainingPolicy)
        -> OnboardingResult
    {
        status == .idle && policy.isAllowed ? .train(id) : .open(id)
    }

    var environmentID: String? {
        switch self {
        case .home, .environments: nil
        case .open(let id), .train(let id): id
        }
    }

    var tab: AppTab {
        self == .home ? .home : .train
    }
}
