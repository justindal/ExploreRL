import Foundation

struct HomeRun: Hashable {
    enum Source: Hashable {
        case hero
        case closeAgent
        case recentRun
        case suggestion
        case environment(String)
        case agent(UUID)
    }

    let environmentID: String
    let source: Source

    func returnSource(currentRunID: String?) -> Source {
        environmentID == currentRunID ? .hero : source
    }
}
