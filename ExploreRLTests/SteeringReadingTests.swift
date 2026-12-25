import Testing

@testable import ExploreRL

struct SteeringReadingTests {
    @Test func positiveAnglesPointLeft() {
        let reading = SteeringReading(angle: 0.4)
        #expect(reading.label == "23°")
        #expect(reading.accessibilityLabel == "steering 23 degrees left")
    }

    @Test func negativeAnglesPointRight() {
        let reading = SteeringReading(angle: -0.4)
        #expect(reading.label == "23°")
        #expect(reading.accessibilityLabel == "steering 23 degrees right")
    }

    @Test(arguments: [0, 0.001, .nan, .infinity] as [Float])
    func smallOrInvalidAnglesReadAsStraight(angle: Float) {
        #expect(SteeringReading(angle: angle).accessibilityLabel == "steering straight")
    }
}
