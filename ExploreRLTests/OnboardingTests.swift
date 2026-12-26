import Testing

@testable import ExploreRL

struct OnboardingTests {
    @Test func pickingStartsTrainingWhenNothingIsRunning() {
        let result = OnboardingResult.picking("CartPole", status: .idle, policy: .allowed)
        #expect(result == .train("CartPole"))
        #expect(result.tab == .train)
    }

    @Test func pickingOnlyOpensWhenARunExists() {
        #expect(
            OnboardingResult.picking("CartPole", status: .paused, policy: .allowed)
                == .open("CartPole"))
        #expect(
            OnboardingResult.picking("CartPole", status: .idle, policy: .denied("Busy"))
                == .open("CartPole"))
    }

    @Test func leavingWithoutAPickHasNoEnvironment() {
        #expect(OnboardingResult.home.tab == .home)
        #expect(OnboardingResult.environments.tab == .train)
        #expect(OnboardingResult.environments.environmentID == nil)
    }

    @Test func poleFallsAtFirstAndBalancesOnceTrained() {
        #expect(falls(practice: 0) > 5)
        #expect(falls(practice: 0.3) > 0)
        #expect(falls(practice: 1) == 0)
    }

    private func falls(practice: Double) -> Int {
        var run = PracticeRun()
        for _ in 0..<1_800 { run.advance(by: 1.0 / 60, practice: practice) }
        return run.falls
    }
}
