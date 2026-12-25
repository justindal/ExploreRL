import Foundation

struct SpeedComparison: Equatable {
    enum Trend {
        case faster
        case same
        case slower
    }

    let trend: Trend
    let text: String

    init(current: TrainingSpeed, previous: TrainingSpeed) {
        let change = previous.measuredDuration / current.measuredDuration - 1
        let date = previous.measuredAt.formatted(.dateTime.month().day())
        let percent = abs(change).formatted(.percent.precision(.fractionLength(0)))
        if !change.isFinite || abs(change) < 0.05 {
            trend = .same
            text = "About the same as your last check on \(date)"
        } else if change > 0 {
            trend = .faster
            text = "\(percent) faster than your last check on \(date)"
        } else {
            trend = .slower
            text = "\(percent) slower than your last check on \(date)"
        }
    }
}
