import SwiftUI

extension PosterPen {
    func drawFallingBlocks() {
        let colors: [UInt32] = [0xE5402B, 0x9ED8E8, 0xFFD84D, 0xF2A0B5, 0x7FB069, 0xF2913D]
        for (row, gap) in [4...4, 3...5].enumerated() {
            for column in -60..<70 where !gap.contains(column) {
                let index = (column + 60 + row * 3) / 2
                block(column, 176 - Double(row) * 20, colors[index % colors.count])
            }
        }
        for (column, y) in [(3, 156.0), (4, 156.0), (5, 156.0), (4, 176.0)] {
            rect(Double(column) * 20 + 1, y + 1, 18, 18, 0xFFFFFF, radius: 4, opacity: 0.12)
        }
        for (column, y) in [(3, 88.0), (4, 88.0), (5, 88.0), (4, 108.0)] {
            block(column, y, 0xFFD84D)
        }
    }

    func drawMinesweeper() {
        let numbers: [[Int: (String, UInt32)]] = [
            [0: ("1", 0x2F7FC1), 1: ("1", 0x2F7FC1)],
            [0: ("2", 0x3F9152), 1: ("2", 0x3F9152), 2: ("2", 0x3F9152)],
            [:],
        ]
        for (row, open) in numbers.enumerated() {
            for column in -30..<34 {
                let x = Double(column) * 40 + 12
                let y = Double(row) * 40 + 74
                if let number = open[column] {
                    rect(x, y, 36, 36, 0xF5E9C8, radius: 7)
                    text(number.0, x + 18, y + 18, size: 22, number.1)
                } else {
                    rect(x, y, 36, 36, 0x24707C, radius: 7)
                    rect(x, y, 36, 32, 0x43A0A8, radius: 7)
                }
            }
        }
        flag(105, 80, 102)
        for spike in [(12.0, 0.0), (0.0, 12.0), (8.5, 8.5), (8.5, -8.5)] {
            line(
                [(70 - spike.0, 170 - spike.1), (70 + spike.0, 170 + spike.1)], 0x10182F, width: 3)
        }
        dot(70, 170, 9, 0x10182F)
        dot(67, 167, 2.5, 0xFFFFFF)
    }

    private func block(_ column: Int, _ y: Double, _ color: UInt32) {
        let x = Double(column) * 20
        rect(x + 1, y + 1, 18, 18, color, radius: 4)
        dot(x + 10, y + 10, 3.4, 0x10182F, opacity: 0.16)
    }
}
