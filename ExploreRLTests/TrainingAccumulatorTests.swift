import Testing
@testable import ExploreRL

struct TrainingAccumulatorTests {
    @Test
    func testShouldDisplaySnapshot_whenSpeedIsUnlimited_isTrueAtMostSixtyTimesASecond() {
        let accumulator = TrainingAccumulator()
        let start = ContinuousClock.now
        let shown = (0..<2_000).count { step in
            accumulator.shouldDisplaySnapshot(
                renderFPS: 0, at: start + .microseconds(step * 500))
        }
        #expect((55...60).contains(shown))
    }

    @Test
    func testShouldDisplaySnapshot_whenSpeedIsLimited_isAlwaysTrue() {
        let accumulator = TrainingAccumulator()
        let time = ContinuousClock.now
        for _ in 0..<5 {
            #expect(accumulator.shouldDisplaySnapshot(renderFPS: 120, at: time))
        }
    }

    @Test
    func testDrain_whenSnapshotWasNotDisplayed_returnsTheLatest() throws {
        let accumulator = TrainingAccumulator()
        for step in 0..<3 { accumulator.recordSnapshot(step) }
        #expect(try #require(accumulator.drain().renderSnapshot as? Int) == 2)
        #expect(accumulator.drain().renderSnapshot == nil)
    }
}
