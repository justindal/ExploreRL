enum OnboardingStep: Int, CaseIterable {
    case welcome
    case learning
    case choice

    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }
}
