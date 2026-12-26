import Gymnazo
import SwiftUI

struct SnakeBoard: View {
    let previous: SnakeSnapshot
    let current: SnakeSnapshot
    let progress: Double

    var body: some View {
        Canvas { context, size in
            let cell = size.width / Double(max(1, current.columns))
            let pen = PosterPen(context: context)
            for row in 0..<current.rows {
                for column in 0..<current.columns where (row + column).isMultiple(of: 2) {
                    pen.rect(Double(column) * cell, Double(row) * cell, cell, cell, 0x235743)
                }
            }
            if let food = current.food { drawApple(pen, at: center(food, cell), cell: cell) }
            drawSnake(pen, cell: cell)
        }
        .background(Color(hex: 0x1E4D3A))
        .accessibilityLabel("Snake, \(current.score) apples eaten")
    }

    private func drawApple(_ pen: PosterPen, at center: CGPoint, cell: Double) {
        pen.dot(center.x, center.y + cell * 0.04, cell * 0.34, 0xE5402B)
        pen.ellipse(
            center.x + cell * 0.12, center.y - cell * 0.34, cell * 0.15, cell * 0.08, 0x7FB069)
    }

    private func drawSnake(_ pen: PosterPen, cell: Double) {
        guard let head = current.body.first, let tail = current.body.last else { return }
        let hasMoved = previous.body.first != head
        let start = hasMoved ? previous.body.first ?? head : head
        let face = between(center(start, cell), center(head, cell))
        let end = between(center(previous.body.last ?? tail, cell), center(tail, cell))
        let points = [face] + current.body.dropFirst().map { center($0, cell) } + [end]
        pen.line(points.map { ($0.x, $0.y) }, 0xA6D75B, width: cell * 0.7)
        pen.dot(face.x, face.y, cell * 0.45, 0xA6D75B)

        let neck = current.body.count > 1 ? center(current.body[1], cell) : face
        let ahead = center(head, cell)
        let forward = CGPoint(x: (ahead.x - neck.x) / cell, y: (ahead.y - neck.y) / cell)
        for side in [-1.0, 1] {
            pen.dot(
                face.x + (forward.x * 0.14 - forward.y * 0.2 * side) * cell,
                face.y + (forward.y * 0.14 + forward.x * 0.2 * side) * cell, cell * 0.09, 0x10182F)
        }
    }

    private func center(_ position: SnakeCell, _ cell: Double) -> CGPoint {
        CGPoint(
            x: (Double(position.x) + 0.5) * cell,
            y: (Double(current.rows - 1 - position.y) + 0.5) * cell)
    }

    private func between(_ start: CGPoint, _ end: CGPoint) -> CGPoint {
        CGPoint(
            x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
    }
}
