import Foundation

nonisolated struct RewardCurve: Equatable {
    struct Point: Equatable, Identifiable, Codable {
        let step: Int
        let value: Double

        var id: Int { step }
    }

    struct Change: Equatable {
        let amount: Double
        let steps: Int
    }

    private(set) var episodes: [Point] = []
    private(set) var average: [Point] = []
    private(set) var change: Change?
    private var bounds: ClosedRange<Double>?

    init(steps: [Int], rewards: [Double], window: Int = 100, maximumPoints: Int = 120) {
        let count = min(steps.count, rewards.count)
        guard count > 0 else { return }

        var averages: [Double] = []
        averages.reserveCapacity(count)
        var sum = 0.0
        for index in 0..<count {
            sum += rewards[index]
            if index >= window { sum -= rewards[index - window] }
            averages.append(sum / Double(min(index + 1, window)))
        }

        let stride = ChartScale.bucketSize(count: count, maximumBuckets: maximumPoints)
        for index in Swift.stride(from: 0, to: count, by: stride) {
            episodes.append(Point(step: steps[index], value: rewards[index]))
            average.append(Point(step: steps[index], value: averages[index]))
        }
        if (count - 1) % stride != 0 {
            average.append(Point(step: steps[count - 1], value: averages[count - 1]))
        }
        if let low = rewards.prefix(count).min(), let high = rewards.prefix(count).max() {
            bounds = low...high
        }
        change = Self.change(steps: steps.prefix(count), averages: averages)
    }

    func average(near step: Int) -> Point? {
        average.min { abs($0.step - step) < abs($1.step - step) }
    }

    /// Where the average was at `steps`, without the ones before the curve begins.
    ///
    /// Steps after the last episode share the end of the curve.
    func marks(at steps: [Int]) -> [Point] {
        guard let last = average.last else { return [] }
        var marks = steps.filter { $0 < last.step }.compactMap(mark)
        if steps.contains(where: { $0 >= last.step }) { marks.append(last) }
        return marks
    }

    private func mark(at step: Int) -> Point? {
        guard let index = average.firstIndex(where: { $0.step > step }), index > 0 else {
            return nil
        }
        let (start, end) = (average[index - 1], average[index])
        let progress = Double(step - start.step) / Double(end.step - start.step)
        return Point(step: step, value: start.value + (end.value - start.value) * progress)
    }

    func isWithinReach(_ goal: Double) -> Bool {
        guard let bounds else { return false }
        let span = bounds.upperBound - bounds.lowerBound
        return ((bounds.lowerBound - span)...(bounds.upperBound + span)).contains(goal)
    }

    func valueRange(including goal: Double?) -> ClosedRange<Double> {
        guard let bounds else { return 0...1 }
        return ChartScale.values(
            covering: min(bounds.lowerBound, goal ?? bounds.lowerBound),
            max(bounds.upperBound, goal ?? bounds.upperBound))
    }

    private static func change(steps: ArraySlice<Int>, averages: [Double]) -> Change? {
        guard let latest = steps.last, let current = averages.last else { return nil }
        guard
            let span = [100_000, 10_000, 1_000].first(where: { $0 <= latest / 3 }),
            let index = steps.lastIndex(where: { $0 <= latest - span })
        else { return nil }
        return Change(amount: current - averages[index], steps: span)
    }
}
