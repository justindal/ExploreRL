import Foundation

enum SettingScale: Equatable {
    case linear(step: Double?)
    case logarithmic
    case doubling

    func position(of value: Double, in range: ClosedRange<Double>) -> Double {
        let value = min(max(value, range.lowerBound), range.upperBound)
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        guard usesLogarithm(in: range) else { return (value - range.lowerBound) / span }
        return log(value / range.lowerBound) / log(range.upperBound / range.lowerBound)
    }

    func value(at position: Double, in range: ClosedRange<Double>) -> Double {
        let position = min(max(position, 0), 1)
        if position == 0 { return range.lowerBound }
        if position == 1 { return range.upperBound }
        let raw: Double
        if usesLogarithm(in: range) {
            raw = range.lowerBound * pow(range.upperBound / range.lowerBound, position)
        } else {
            raw = range.lowerBound + (range.upperBound - range.lowerBound) * position
        }
        return min(max(rounded(raw, in: range), range.lowerBound), range.upperBound)
    }

    private func usesLogarithm(in range: ClosedRange<Double>) -> Bool {
        if case .linear = self { return false }
        return range.lowerBound > 0
    }

    private func rounded(_ value: Double, in range: ClosedRange<Double>) -> Double {
        switch self {
        case .linear(let step):
            let step = step ?? Self.tidyStep(for: range.upperBound - range.lowerBound)
            return ((value / step).rounded() * step).rounded(toSignificantDigits: 8)
        case .logarithmic:
            return value.rounded(toSignificantDigits: 2)
        case .doubling:
            return value > 0 ? pow(2, log2(value).rounded()) : value
        }
    }

    private static func tidyStep(for span: Double) -> Double {
        let target = span / 100
        let magnitude = pow(10, floor(log10(target)))
        let step = [1.0, 2, 5, 10].first { $0 * magnitude >= target * 0.999 } ?? 10
        return step * magnitude
    }
}

extension Double {
    func rounded(toSignificantDigits digits: Int) -> Double {
        guard self != 0, isFinite else { return self }
        return Double(String(format: "%.\(max(0, digits - 1))e", self)) ?? self
    }
}
