nonisolated enum PlaySpeed: String, CaseIterable, Codable, Sendable {
    case easy, normal, fast

    var title: String {
        switch self {
        case .easy: "Easy"
        case .normal: "Normal"
        case .fast: "Fast"
        }
    }
}
