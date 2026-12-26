import Gymnazo
import Testing

@testable import ExploreRL

struct ExploreItemTests {
    @Test
    func everyArcadeEnvironmentHasALearnPage() async {
        let specs = await Gymnazo.registry().values.filter { $0.category == .arcade }
        let pages = ExploreItem.allCases.filter { $0.environmentKind == .arcade }
        #expect(!specs.isEmpty)
        #expect(Set(specs.map(\.title)) == Set(pages.map(\.title)))
    }

    @Test
    func everyTopicIsListedOnce() {
        let listed = ExploreSection.allCases.flatMap(\.items)
        #expect(listed.count == ExploreItem.allCases.count)
        #expect(Set(listed) == Set(ExploreItem.allCases))
    }
}
