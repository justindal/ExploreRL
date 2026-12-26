import Foundation

struct OptimizerColumn: Identifiable {
    let title: String
    let prefix: String

    var id: String { prefix }

    func settingID(_ value: Value) -> String { prefix + value.rawValue }

    enum Value: String, CaseIterable {
        case beta1 = "Beta1"
        case beta2 = "Beta2"
        case epsilon = "Eps"

        var title: String {
            switch self {
            case .beta1: "Beta 1"
            case .beta2: "Beta 2"
            case .epsilon: "Epsilon"
            }
        }
    }

    static let all = [
        OptimizerColumn(title: "Value", prefix: "optimizer"),
        OptimizerColumn(title: "Actor", prefix: "optimizerActor"),
        OptimizerColumn(title: "Critics", prefix: "optimizerCritic"),
        OptimizerColumn(title: "Entropy", prefix: "optimizerEntropy"),
    ]
}
