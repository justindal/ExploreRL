import Gymnazo
import SwiftUI

struct PlayBoard: View {
    let game: PlayGame
    let lane: PlayLaneState
    let isMoving: Bool
    var message: String?
    var cornerRadius = StageCard.cornerRadius
    @Environment(\.playPalette) private var palette

    var body: some View {
        PlayBoardLayout(ratios: game.boardRatios) {
            picture
                .overlay { Color.black.opacity(lane.isOver ? 0.28 : 0) }
                .clipShape(shape)
                .overlay { shape.strokeBorder(palette.ink.opacity(0.22), lineWidth: 1.5) }
                .overlay(alignment: isThumbnail ? .center : .bottom) { pill }
                .background { shape.shadow(color: .black.opacity(0.22), radius: 14, y: 8) }
                .animation(.smooth(duration: 0.25), value: lane.isOver)
                .animation(.smooth(duration: 0.2), value: message)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var picture: some View {
        switch (lane.previousPicture, lane.frame.picture) {
        case (.flappyBird(let previous), .flappyBird(let current)):
            timeline {
                FlappyBirdBoard(
                    previous: previous, current: current, progress: $0, steps: lane.moves.count)
            }
        case (.snake(let previous), .snake(let current)):
            timeline { SnakeBoard(previous: previous, current: current, progress: $0) }
        case (_, .tiles(let board)):
            SlidingTilesBoard(board: lane.tiles, score: board.score)
        default:
            Color.clear
        }
    }

    private func timeline(@ViewBuilder _ board: @escaping (Double) -> some View) -> some View {
        TimelineView(.animation(paused: !isMoving)) { timeline in
            board(isMoving ? lane.progress(at: timeline.date) : 1)
        }
    }

    @ViewBuilder
    private var pill: some View {
        if let message {
            Text(message)
                .font(.app(isThumbnail ? .footnote : .headline).weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color(hex: 0x10182F))
                .padding(.horizontal, isThumbnail ? 12 : 22)
                .padding(.vertical, isThumbnail ? 7 : 12)
                .background(.white, in: .capsule)
                .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                .padding(isThumbnail ? 8 : 24)
                .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }

    private var isThumbnail: Bool { cornerRadius < StageCard.cornerRadius }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }
}
