import SwiftUI

struct WatchRequest: Identifiable {
    let session: SavedSession

    var id: UUID { session.id }
}

struct OpenWatchAction {
    var perform: (WatchRequest) -> Void = { _ in }

    func callAsFunction(_ session: SavedSession) {
        perform(WatchRequest(session: session))
    }
}

extension EnvironmentValues {
    @Entry var openWatch = OpenWatchAction()
}
