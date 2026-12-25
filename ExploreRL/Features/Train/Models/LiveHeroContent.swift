import Foundation

enum LiveHeroContent: String, CaseIterable, Identifiable {
    case environment
    case chart

    var id: Self { self }

    var title: String {
        switch self {
        case .environment: "Show the environment"
        case .chart: "Show the reward chart"
        }
    }

    var symbol: String {
        switch self {
        case .environment: "play.rectangle"
        case .chart: "chart.xyaxis.line"
        }
    }
}
