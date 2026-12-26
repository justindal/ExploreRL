import SwiftUI

struct PlayRequest: Identifiable {
    let id = UUID()
    let game: PlayGame
    var opponentID: UUID?
}

struct OpenPlayAction {
    var perform: (PlayRequest) -> Void = { _ in }

    func callAsFunction(_ game: PlayGame, against session: SavedSession? = nil) {
        perform(PlayRequest(game: game, opponentID: session?.id))
    }
}

extension EnvironmentValues {
    @Entry var openPlay = OpenPlayAction()
}

extension SavedSession {
    var playGame: PlayGame? {
        [.dqn, .ppo].contains(algorithmType) ? PlayGame(environmentID: environmentID) : nil
    }
}
