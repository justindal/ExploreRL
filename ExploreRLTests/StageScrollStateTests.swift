import Testing
@testable import ExploreRL

struct StageScrollStateTests {
    @Test
    func testScrollState_whenTitleIsBelowThePicture_waitsForItToPassTheBar() {
        let early = StageScrollState(offset: 80, headerHeight: 400, titleBottom: 320)
        #expect(early.bar == 1)
        #expect(early.title == 0)
        let late = StageScrollState(offset: 320, headerHeight: 400, titleBottom: 320)
        #expect(late.title == 1)
        #expect(late.sheet == 0)
    }

    @Test
    func testScrollState_whenHeaderIsPinned_changesTheBarOnlyOnceTheSheetReachesIt() {
        let covering = StageScrollState(
            offset: 200, headerHeight: 400, titleBottom: 320, pinsHeader: true)
        #expect(covering.title == 1)
        #expect(covering.bar == 0)
        #expect(covering.sheet == 0)
        let touching = StageScrollState(
            offset: 405, headerHeight: 400, titleBottom: 320, pinsHeader: true)
        #expect(touching.sheet == 0)
        let covered = StageScrollState(
            offset: 426, headerHeight: 400, titleBottom: 320, pinsHeader: true)
        #expect(covered.bar == 1)
        #expect(covered.sheet == 1)
    }

    @Test
    func testScrollState_whenHeaderIsPinned_keepsTheTitleUntilTheSheetCoversIt() {
        let resting = StageScrollState(
            offset: 60, headerHeight: 400, titleBottom: 320, pinsHeader: true)
        #expect(resting.title == 0)
    }
}
