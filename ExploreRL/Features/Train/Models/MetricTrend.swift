struct MetricTrend: Equatable {
    let points: [Double]
    let latest: Double?

    init(values: [Double], averages: Bool, maximumPoints: Int = 40) {
        let window = averages ? 100 : 1
        let recent = values.suffix(window)
        latest = recent.isEmpty ? nil : recent.reduce(0, +) / Double(recent.count)

        let size = ChartScale.bucketSize(count: values.count, maximumBuckets: maximumPoints)
        points = stride(from: 0, to: values.count, by: size).map { start in
            let end = min(start + size, values.count)
            let start = averages ? max(0, end - size) : start
            guard averages else { return values[end - 1] }
            let samples = stride(from: start, to: end, by: max(1, (end - start) / 20)).map { values[$0] }
            return samples.reduce(0, +) / Double(samples.count)
        }
    }

    var heights: [Double] {
        guard let low = points.min(), let high = points.max(), high > low else {
            return points.map { _ in 0.5 }
        }
        return points.map { ($0 - low) / (high - low) }
    }
}
