import CoreGraphics
import Testing
@testable import ExploreRL

struct StageCardTests {
    @Test
    func testHiddenTop_whenAtRestOrPulledDown_showsTheWholeCard() {
        for minY in [StageCard.topGap, 60] {
            #expect(StageCard.hiddenTop(minY: minY, height: 270) == 0)
        }
    }

    @Test
    func testHiddenTop_whenScrolled_keepsTheCardBelowTheBar() {
        for minY in [0, -40, -200] as [CGFloat] {
            let hidden = StageCard.hiddenTop(minY: minY, height: 270)
            #expect(minY + hidden == StageCard.topGap)
        }
    }

    @Test
    func testHiddenTop_whenScrolledPast_neverHidesMoreThanTheCard() {
        #expect(StageCard.hiddenTop(minY: -900, height: 270) == 270)
        #expect(StageCard.hiddenTop(minY: -50, height: 0) == 0)
    }

    @Test
    func testScrollState_whenTitleIsBelowThePicture_waitsForItToPassTheBar() {
        let early = StageScrollState(offset: 80, headerHeight: 400, titleBottom: 320)
        #expect(early.bar == 1)
        #expect(early.title == 0)
        let late = StageScrollState(offset: 320, headerHeight: 400, titleBottom: 320)
        #expect(late.title == 1)
        #expect(late.sheet == 0)
    }
}
