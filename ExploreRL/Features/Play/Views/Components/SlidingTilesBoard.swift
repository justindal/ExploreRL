import SwiftUI

struct SlidingTilesBoard: View {
    let board: SlidingTiles
    let score: Int
    @State private var width = 0.0

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<SlidingTiles.side * SlidingTiles.side, id: \.self) { cell in
                RoundedRectangle(cornerRadius: tile * 0.14, style: .continuous)
                    .fill(Color(hex: 0xD8C9B2))
                    .frame(width: tile, height: tile)
                    .offset(offset(of: cell))
            }
            ForEach(board.tiles) { tile in
                SlidingTileView(tile: tile, side: self.tile)
                    .offset(offset(of: tile.cell))
                    .zIndex(tile.isAbsorbed ? 0 : 1)
                    .transition(
                        .asymmetric(insertion: .scale(scale: 0.4).combined(with: .opacity), removal: .identity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(hex: 0xC9B79E))
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
        .animation(.snappy(duration: 0.14), value: board)
        .accessibilityElement()
        .accessibilityLabel("2048 board, score \(score)")
        .accessibilityValue(rows)
    }

    private var gap: Double { width * 0.028 }

    private var tile: Double {
        max(0, (width - gap * Double(SlidingTiles.side + 1)) / Double(SlidingTiles.side))
    }

    private func offset(of cell: Int) -> CGSize {
        CGSize(
            width: gap + Double(cell % SlidingTiles.side) * (tile + gap),
            height: gap + Double(cell / SlidingTiles.side) * (tile + gap))
    }

    private var rows: String {
        let values = board.values
        return stride(from: 0, to: values.count, by: SlidingTiles.side).map { start in
            values[start..<start + SlidingTiles.side]
                .map { $0 == 0 ? "empty" : "\($0)" }.joined(separator: " ")
        }
        .joined(separator: ", ")
    }
}

private struct SlidingTileView: View {
    let tile: SlidingTiles.Tile
    let side: Double

    var body: some View {
        Text(verbatim: "\(tile.value)")
            .font(.system(size: side * textScale, weight: .bold))
            .foregroundStyle(tile.value <= 4 ? Color(hex: 0x6B5B45) : .white)
            .frame(width: side, height: side)
            .background(color, in: .rect(cornerRadius: side * 0.14, style: .continuous))
            .phaseAnimator([1, 1.12, 1], trigger: tile.merges) { view, scale in
                view.scaleEffect(scale)
            } animation: { _ in
                .snappy(duration: 0.1)
            }
    }

    private var textScale: Double {
        switch tile.value {
        case ..<100: 0.44
        case ..<1_000: 0.36
        case ..<10_000: 0.29
        default: 0.23
        }
    }

    private var color: Color {
        switch tile.value {
        case 2: .white
        case 4: Color(hex: 0xFBEFD9)
        case 8: Color(hex: 0xF2B179)
        case 16: Color(hex: 0xEE9460)
        case 32: Color(hex: 0xEA7A4B)
        case 64: Color(hex: 0xE5603B)
        case 128: Color(hex: 0xDDB65C)
        case 256: Color(hex: 0xDDB04A)
        case 512: Color(hex: 0xDDAA38)
        case 1_024: Color(hex: 0xE0AE2E)
        case 2_048: Color(hex: 0xE8BE3F)
        default: Color(hex: 0x3B2140)
        }
    }
}
