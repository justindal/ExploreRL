import Testing

@testable import ExploreRL

struct SessionNameTests {
    @Test func firstSaveUsesTheEnvironmentTitle() {
        #expect(SessionName.suggested(for: "Cliff Walking", existing: ["Taxi"]) == "Cliff Walking")
    }

    @Test func laterSavesTakeTheNextFreeNumber() {
        let existing = ["cliff walking", "Cliff Walking 2", "Cliff Walking 4"]
        #expect(SessionName.suggested(for: "Cliff Walking", existing: existing) == "Cliff Walking 3")
    }
}
