import SwiftUI

struct EnvironmentPosterArt: View {
    let poster: EnvironmentPoster
    var bottomInset: CGFloat = 0
    var fillsSky = false

    static let canvasSize = CGSize(width: 180, height: 196)

    var body: some View {
        Canvas { context, size in
            let size = CGSize(width: size.width, height: max(1, size.height - bottomInset))
            let scale = scale(for: size)
            context.translateBy(
                x: (size.width - Self.canvasSize.width * scale) / 2,
                y: size.height - Self.canvasSize.height * scale
            )
            context.scaleBy(x: scale, y: scale)
            draw(PosterPen(context: context))
        }
        .background(poster.background)
        .accessibilityHidden(true)
    }

    private func scale(for size: CGSize) -> CGFloat {
        let horizontal = size.width / Self.canvasSize.width
        let vertical = size.height / Self.canvasSize.height
        return horizontal > vertical * 1.2 ? vertical * 0.85 : max(horizontal, vertical)
    }

    private func draw(_ pen: PosterPen) {
        switch poster {
        case .cartPole: pen.drawCartPole()
        case .mountainCar: pen.drawMountainCar()
        case .pendulum: pen.drawPendulum()
        case .acrobot: pen.drawAcrobot()
        case .drone: pen.drawDrone()
        case .metroRunner: pen.drawMetroRunner()
        case .flappyBird: pen.drawFlappyBird()
        case .snake: pen.drawSnake()
        case .brickBreaker: pen.drawBrickBreaker()
        case .twentyFortyEight: pen.drawTwentyFortyEight()
        case .fallingBlocks: pen.drawFallingBlocks()
        case .minesweeper: pen.drawMinesweeper()
        case .frozenLake: pen.drawFrozenLake(fillsSky: fillsSky)
        case .blackjack: pen.drawBlackjack()
        case .taxi: pen.drawTaxi()
        case .cliffWalking: pen.drawCliffWalking()
        case .keyDoor: pen.drawKeyDoor()
        case .lunarLander: pen.drawLunarLander()
        case .carRacing: pen.drawCarRacing()
        case .generic: pen.drawGeneric()
        }
    }
}

#Preview {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))]) {
            ForEach(EnvironmentPoster.allCases, id: \.self) { poster in
                EnvironmentPosterArt(poster: poster)
                    .aspectRatio(180 / 196, contentMode: .fit)
                    .clipShape(.rect(cornerRadius: 26))
            }
        }
        .padding()
    }
}
