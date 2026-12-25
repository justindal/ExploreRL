import Foundation

struct SteeringReading: Equatable {
    let degrees: Int

    init(angle: Float) {
        degrees = angle.isFinite ? Int((angle * 180 / .pi).rounded()) : 0
    }

    var label: String { "\(abs(degrees))°" }

    var accessibilityLabel: String {
        if degrees == 0 { return "steering straight" }
        return "steering \(abs(degrees)) degrees \(degrees > 0 ? "left" : "right")"
    }
}
