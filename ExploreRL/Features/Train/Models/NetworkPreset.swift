import Foundation

enum NetworkPreset: CaseIterable {
    case small
    case medium
    case large

    var title: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        }
    }

    var layers: [Int] {
        switch self {
        case .small: [64, 64]
        case .medium: [128, 128]
        case .large: [256, 256]
        }
    }

    init?(layers: [Int]) {
        guard let match = Self.allCases.first(where: { $0.layers == layers }) else { return nil }
        self = match
    }
}
