import Foundation

enum NetworkLayerSize {
    static let limits = 1...4_096
    static let counts = 1...6
    private static let steps = [8, 16, 32, 64, 128, 256, 512, 1_024, 2_048]

    static func next(after size: Int) -> Int? { steps.first { $0 > size } }

    static func previous(before size: Int) -> Int? { steps.last { $0 < size } }

    static func limited(_ size: Double) -> Int {
        Int(min(max(size.rounded(), Double(limits.lowerBound)), Double(limits.upperBound)))
    }
}
