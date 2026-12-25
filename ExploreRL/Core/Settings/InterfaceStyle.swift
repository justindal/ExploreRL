enum InterfaceStyle: String, CaseIterable, Identifiable {
    case posters
    case simplified

    var id: Self { self }

    var title: String {
        switch self {
        case .posters: "Modern"
        case .simplified: "Simplified"
        }
    }
}
