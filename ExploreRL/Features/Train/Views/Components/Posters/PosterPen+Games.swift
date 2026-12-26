import SwiftUI

extension PosterPen {
    func drawMetroRunner() {
        shape([(-60, 260), (62, 76), (118, 76), (240, 260)], 0x202A42)
        for x in [(62.0, -60.0), (81.0, 40.0), (99.0, 140.0), (118.0, 240.0)] {
            line([(x.0, 76), (x.1, 260)], 0x9AA7C7, width: 2, opacity: 0.7)
        }
        rect(98, 82, 34, 48, 0xE5402B, radius: 6)
        rect(103, 89, 24, 16, 0xBFE3F2, radius: 3)
        dot(105, 122, 2.5, 0xFFD84D)
        dot(125, 122, 2.5, 0xFFD84D)
        dot(62, 134, 7, 0xF7C98B)
        line([(62, 145), (59, 160)], 0xFFD84D, width: 11)
        line([(58, 166), (50, 180)], 0xFFFFFF, width: 5)
        line([(61, 166), (69, 178)], 0xFFFFFF, width: 5)
    }

    func drawFlappyBird() {
        for pipe in [(20.0, 148.0), (126.0, 128.0)] {
            rect(pipe.0, pipe.1, 34, 200, 0x3F9152)
            rect(pipe.0 - 4, pipe.1, 42, 13, 0x2F7040, radius: 3)
        }
        rect(-1200, 184, 2580, 200, 0xE3CD8D)
        ellipse(86, 104, 16, 13, 0xF6C22F)
        shape([(100, 101), (113, 106), (100, 110)], 0xE5702B)
        dot(92, 99, 4.5, 0xFFFFFF)
        dot(93.5, 99, 2, 0x10182F)
        ellipse(78, 107, 8, 5, 0xFFF3C4)
    }

    func drawSnake() {
        for row in 0..<6 {
            for column in -60..<70 where (row + column).isMultiple(of: 2) {
                rect(Double(column) * 20, 76 + Double(row) * 20, 20, 20, 0x235743)
            }
        }
        line(
            [(30, 166), (30, 126), (70, 126), (70, 146), (110, 146), (110, 106)], 0xA6D75B,
            width: 14)
        dot(110, 106, 9, 0xA6D75B)
        dot(106, 103, 2, 0x10182F)
        dot(114, 103, 2, 0x10182F)
        dot(150, 106, 7.5, 0xE5402B)
    }

    func drawBrickBreaker() {
        let colors: [UInt32] = [0xE5402B, 0xF2913D, 0xF6C22F]
        for row in 0..<3 {
            for column in -40..<46 where !(row == 2 && (3...4).contains(column)) {
                rect(
                    Double(column) * 30 + 2, 72 + Double(row) * 15, 26, 11, colors[row], radius: 2.5)
            }
        }
        line([(104, 150), (88, 128)], 0xFFFFFF, width: 2, opacity: 0.3)
        dot(108, 156, 6, 0xFFFFFF)
        rect(72, 176, 56, 9, 0x9ED8E8, radius: 4.5)
    }

    func drawTwentyFortyEight() {
        let tiles: [(Double, Double, String, UInt32, UInt32)] = [
            (36, 78, "2", 0xFFFFFF, 0x6B5B45), (92, 78, "8", 0xF2B179, 0xFFFFFF),
            (36, 134, "64", 0xE5603B, 0xFFFFFF), (92, 134, "2048", 0xE8BE3F, 0xFFFFFF),
        ]
        rect(28, 70, 124, 124, 0xC9B79E, radius: 12)
        for tile in tiles {
            rect(tile.0, tile.1, 52, 52, tile.3, radius: 8)
            text(tile.2, tile.0 + 26, tile.1 + 26, size: tile.2.count > 2 ? 17 : 24, tile.4)
        }
    }

    func drawFrozenLake(fillsSky: Bool = false) {
        let top = fillsSky ? -396.0 : 84
        rect(-1200, top, 2580, 484 - top, 0xE9F6FB)
        for x in stride(from: -1170.0, through: 1360, by: 45) {
            line([(x, top), (x, 400)], 0xA9D3E6, width: 2)
        }
        for y in stride(from: 158.0, to: top, by: -37) {
            line([(-1200, y), (1380, y)], 0xA9D3E6, width: 2)
        }
        for hole in [(67.0, 140.0), (157.0, 103.0), (22.0, 177.0)] {
            ellipse(hole.0, hole.1, 15, 10, 0x1F5E82)
        }
        rect(146, 168, 22, 17, 0xD9902F, radius: 3)
        line([(147, 175), (167, 175)], 0x3A2408, width: 2)
        dot(112, 138, 10, 0xE5402B)
    }

    func drawBlackjack() {
        rect(40, 86, 58, 82, 0x14132B, radius: 7, opacity: 0.25)
        rect(36, 82, 58, 82, 0xFFFFFF, radius: 7)
        text("A", 50, 97, size: 20, 0x10182F)
        text("♠", 65, 130, size: 32, 0x10182F)
        rect(82, 106, 58, 82, 0x14132B, radius: 7, opacity: 0.25)
        rect(78, 102, 58, 82, 0xFFFFFF, radius: 7)
        text("10", 95, 117, size: 20, 0xC92F22)
        text("♦", 107, 150, size: 32, 0xC92F22)
    }

    func drawTaxi() {
        rect(-1200, 146, 2580, 200, 0x3B3F4A)
        for x in stride(from: -1176.0, through: 1360, by: 34) {
            line([(x, 176), (x + 14, 176)], 0xF5E9C8, width: 3)
        }
        shape([(62, 120), (74, 98), (112, 98), (126, 120)], 0x10182F)
        shape([(70, 118), (79, 103), (91, 103), (91, 118)], 0xBFE3F2)
        shape([(96, 118), (96, 103), (108, 103), (117, 118)], 0xBFE3F2)
        rect(40, 118, 104, 28, 0x10182F, radius: 8)
        for x in stride(from: 44.0, through: 134, by: 12) {
            rect(x, 129, 6, 6, 0xF5CF4B)
        }
        rect(84, 89, 18, 9, 0xFFFFFF, radius: 2)
        for x in [64.0, 120.0] {
            dot(x, 148, 11, 0x14151B)
            dot(x, 148, 4.5, 0xC9CBD6)
        }
    }

    func drawCliffWalking() {
        dot(138, 92, 16, 0xFFF3D6)
        shape([(-1200, 140), (74, 140), (68, 162), (78, 180), (70, 400), (-1200, 400)], 0x8C4A34)
        shape([(122, 140), (1380, 140), (1380, 400), (128, 400), (118, 176), (128, 158)], 0x8C4A34)
        rect(-1200, 136, 1274, 7, 0x5E8A4B)
        rect(122, 136, 1258, 7, 0x5E8A4B)
        dot(48, 108, 6.5, 0x10182F)
        line([(48, 117), (48, 125)], 0x10182F, width: 8)
        line([(47, 127), (43, 134)], 0x10182F, width: 4)
        line([(49, 127), (54, 134)], 0x10182F, width: 4)
        flag(150, 110, 136)
    }

    func drawKeyDoor() {
        rect(-1200, 176, 2580, 200, 0x3E2A4C)
        rect(98, 86, 54, 90, 0x3A2408, radius: 6)
        rect(103, 91, 44, 85, 0xC98238, radius: 4)
        dot(112, 134, 3.5, 0x3A2408)
        dot(48, 130, 13, 0xFFD84D)
        dot(48, 130, 5.5, 0x5A3E6B)
        line([(48, 146), (48, 168)], 0xFFD84D, width: 6)
        line([(50, 158), (58, 158)], 0xFFD84D, width: 5)
        line([(50, 167), (56, 167)], 0xFFD84D, width: 5)
    }
}
