nonisolated enum LiveViewSpeed {
    static let common = [10, 30, 60, 120, 0]

    static func choices(including speed: Int) -> [Int] {
        guard !common.contains(speed) else { return common }
        return (common.dropLast() + [speed]).sorted() + [0]
    }

    static func title(_ speed: Int) -> String {
        speed <= 0 ? "Unlimited" : "\(speed) fps"
    }
}
