import Testing
@testable import ExploreRL

struct RunPreviewTests {
    @Test
    func testIsFolded_whenRendering_isFalse() {
        for isActive in [true, false] {
            for showsChart in [true, false] {
                let preview = RunPreview(
                    isRendering: true, isActive: isActive, showsChartWhenFolded: showsChart)
                #expect(!preview.isFolded)
                #expect(preview.control == (isActive ? .contentPicker : nil))
            }
        }
    }

    @Test
    func testIsFolded_whenRenderingIsOff_unfoldsOnlyForTheChart() {
        let folded = RunPreview(isRendering: false, isActive: true, showsChartWhenFolded: false)
        #expect(folded.isFolded)
        #expect(folded.control == .chartButton)

        let chart = RunPreview(isRendering: false, isActive: true, showsChartWhenFolded: true)
        #expect(!chart.isFolded)
        #expect(chart.control == .chartButton)
    }

    @Test
    func testIsFolded_whenRunEndedWithoutRendering_staysFolded() {
        for showsChart in [true, false] {
            let preview = RunPreview(
                isRendering: false, isActive: false, showsChartWhenFolded: showsChart)
            #expect(preview.isFolded)
            #expect(preview.control == nil)
        }
    }
}
