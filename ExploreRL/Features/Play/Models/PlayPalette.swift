import SwiftUI

struct PlayPalette {
    let background: Color
    let ink: Color
    let colorScheme: ColorScheme?

    init(game: PlayGame, usesPosters: Bool) {
        self.init(environmentID: game.id, usesPosters: usesPosters)
    }

    init(environmentID: String, usesPosters: Bool) {
        let poster = EnvironmentPoster(environmentID: environmentID)
        background = usesPosters ? poster.background : AppColor.paper
        ink = usesPosters ? poster.ink : AppColor.ink
        colorScheme = usesPosters ? (poster.usesDarkInk ? .light : .dark) : nil
    }

    var secondaryInk: Color { ink.opacity(0.75) }
    var fill: Color { ink.opacity(0.1) }
}

extension EnvironmentValues {
    @Entry var playPalette = PlayPalette(game: .flappyBird, usesPosters: true)
}
