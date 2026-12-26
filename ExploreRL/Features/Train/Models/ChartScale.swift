import Foundation

nonisolated enum ChartScale {
    static func values(covering low: Double, _ high: Double) -> ClosedRange<Double> {
        let padding = max((high - low) * 0.04, max(abs(high), abs(low)) * 0.01, 1e-6)
        let step = rounded((high - low + 2 * padding) / 4, to: [1, 2, 5, 10])
        let lower = ((low - padding) / step).rounded(.down) * step
        let upper = ((high + padding) / step).rounded(.up) * step
        return lower...max(upper, lower + step)
    }

    static func growingSteps(from first: Double, to last: Double) -> ClosedRange<Double> {
        guard last > first else { return (first - 1)...(first + 1) }
        let length = rounded(max(1, (last - first) * 1.05), to: [1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10])
        return first...(first + length)
    }

    static func range(
        from lower: Double, to upper: Double, containing values: [Double]
    ) -> ClosedRange<Double> {
        let low = min(lower, values.min() ?? lower)
        return low...max(low, upper, values.max() ?? upper)
    }

    static func bucketSize(count: Int, maximumBuckets: Int) -> Int {
        var size = 1
        while (count + size - 1) / size > maximumBuckets { size *= 2 }
        return size
    }

    private static func rounded(_ value: Double, to factors: [Double]) -> Double {
        let magnitude = pow(10, log10(value).rounded(.down))
        return (factors.first { $0 * magnitude >= value } ?? 10) * magnitude
    }
}
