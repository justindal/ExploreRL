import Foundation

struct TrainingLengthScale: Equatable {
    static let maximumSteps = 1_000_000_000

    let lower: Int
    let upper: Int

    init(steps: Int, trained: Int) {
        if trained > 0 {
            lower = min(trained, Self.maximumSteps)
        } else {
            lower = min(10_000, Self.powerOfTen(atMost: max(1, steps)))
        }
        upper = min(
            Self.maximumSteps,
            max(1_000_000, Self.powerOfTen(atLeast: max(steps, trained + trained / 2))))
    }

    func contains(_ steps: Int) -> Bool { (lower...max(lower, upper)).contains(steps) }

    func position(of steps: Int) -> Double {
        SettingScale.logarithmic.position(of: Double(steps), in: range)
    }

    func steps(at position: Double) -> Int {
        Int(SettingScale.logarithmic.value(at: position, in: range).rounded())
    }

    private var range: ClosedRange<Double> { Double(lower)...Double(max(lower, upper)) }

    private static func powerOfTen(atMost value: Int) -> Int {
        var power = 1
        while power <= value / 10 { power *= 10 }
        return power
    }

    private static func powerOfTen(atLeast value: Int) -> Int {
        let power = powerOfTen(atMost: max(1, value))
        return power >= value ? power : power * 10
    }
}

extension TrainingConfig {
    func shortestDuration(from trainedSteps: Int) -> TimeInterval? {
        guard renderDuringTraining, renderFPS > 0 else { return nil }
        return Double(max(0, totalTimesteps - trainedSteps)) / Double(renderFPS)
    }
}
