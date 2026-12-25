import CoreGraphics
import Testing
@testable import ExploreRL

struct StagePopOutTests {
    private let size = CGSize(width: 400, height: 270)
    private let topInset: CGFloat = 116

    @Test
    func testInit_whenAtRest_fillsTheNavigationBar() {
        let popOut = StagePopOut(offset: 0, size: size, topInset: topInset)
        #expect(popOut.progress == 0)
        #expect(popOut.scale == 1)
        #expect(popOut.top == -topInset)
        #expect(popOut.topRadius == 0)
    }

    @Test
    func testInit_whenPulledDown_stretchesToCoverTheGap() {
        let popOut = StagePopOut(offset: -40, size: size, topInset: topInset)
        #expect(popOut.top == -topInset)
        #expect(abs((size.height + topInset) * popOut.scale - (size.height + topInset + 40)) < 0.01)
    }

    @Test
    func testInit_whenScrolled_leavesTheMarginAndStaysBelowTheBar() {
        for offset in [StagePopOut.distance, 120, 200] {
            let popOut = StagePopOut(offset: offset, size: size, topInset: topInset)
            #expect(popOut.progress == 1)
            #expect(abs(size.width * (1 - popOut.scale) - StagePopOut.margin * 2) < 0.01)
            let visibleTop = size.height - offset - (size.height - popOut.top) * popOut.scale
            #expect(abs(visibleTop - StagePopOut.pinnedTop) < 0.01)
        }
    }

    @Test
    func testInit_whenScrolledPast_neverHidesMoreThanThePicture() {
        let popOut = StagePopOut(offset: 900, size: size, topInset: topInset)
        #expect(popOut.top == size.height)
    }

    @Test
    func testInit_whenSizeIsUnknown_staysAtRest() {
        let popOut = StagePopOut(offset: 50, size: .zero, topInset: topInset)
        #expect(popOut.progress == 0)
        #expect(popOut.scale == 1)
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
