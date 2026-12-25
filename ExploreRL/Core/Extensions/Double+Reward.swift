import Foundation

extension Double {
    var rewardText: String {
        formatted(.number.precision(.fractionLength(0...(abs(self) < 10 ? 2 : 1))))
    }
}
