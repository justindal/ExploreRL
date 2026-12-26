import SwiftUI

struct HomeNavigation {
    var path = NavigationPath() {
        didSet {
            if path.count < runDepth {
                run = nil
                runDepth = 0
            }
        }
    }
    private(set) var run: HomeRun?
    private var runDepth = 0

    mutating func openRun(_ id: String, from source: HomeRun.Source) {
        closeRun()
        let opened = HomeRun(environmentID: id, source: source)
        path.append(HomeRoute.run(opened))
        runDepth = path.count
        run = opened
    }

    mutating func closeRun() {
        guard run != nil else { return }
        path.removeLast(path.count - runDepth + 1)
    }
}
