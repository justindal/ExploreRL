import Gymnazo
import Testing

@testable import ExploreRL

struct GymnazoErrorTests {
    @Test func invalidSettingsExplainTheProblem() {
        let error: any Error = GymnazoError.invalidConfiguration("batchSize must be positive, got 0.")
        #expect(error.localizedDescription == "batchSize must be positive, got 0.")
    }
}
