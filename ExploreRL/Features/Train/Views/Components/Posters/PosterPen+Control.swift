import SwiftUI

extension PosterPen {
    func drawCartPole() {
        rect(-1200, 156, 2580, 200, 0xD9902F)
        line([(-1200, 156), (1380, 156)], 0x3A2408, width: 2)
        line([(90, 142), (112, 84)], 0xFFF4DC, width: 9)
        rect(62, 136, 56, 28, 0x3A2408, radius: 5)
        dot(90, 142, 5, 0xF2B653)
    }

    func drawMountainCar() {
        dot(128, 98, 22, 0xF7C98B)
        let hill = Path { path in
            path.move(to: CGPoint(x: -1200, y: 60))
            path.addLine(to: CGPoint(x: -200, y: 60))
            path.addLine(to: CGPoint(x: 0, y: 120))
            path.addCurve(
                to: CGPoint(x: 84, y: 176), control1: CGPoint(x: 30, y: 128),
                control2: CGPoint(x: 52, y: 176))
            path.addCurve(
                to: CGPoint(x: 180, y: 100), control1: CGPoint(x: 120, y: 176),
                control2: CGPoint(x: 134, y: 116))
            path.addLine(to: CGPoint(x: 380, y: 70))
            path.addLine(to: CGPoint(x: 1380, y: 70))
            path.addLine(to: CGPoint(x: 1380, y: 400))
            path.addLine(to: CGPoint(x: -1200, y: 400))
            path.closeSubpath()
        }
        context.fill(hill, with: .color(Color(hex: 0x6E2A20)))
        flag(158, 82, 108)
        shape([(52, 146), (74, 163), (69, 170), (47, 153)], 0xFFFFFF)
        dot(52, 159, 5, 0x10182F)
        dot(66, 170, 5, 0x10182F)
    }

    func drawPendulum() {
        dot(90, 134, 50, 0xD9C6A5)
        line([(90, 134), (121, 98)], 0xC0482F, width: 13)
        dot(121, 98, 13, 0xC0482F)
        dot(90, 134, 7, 0x2A1C0A)
    }

    func drawAcrobot() {
        line([(-1200, 92), (1380, 92)], 0x8FC1B5, width: 2, opacity: 0.6)
        line([(90, 104), (66, 142)], 0xF3E3B3, width: 11)
        line([(66, 142), (108, 168)], 0xE9A23B, width: 11)
        dot(90, 104, 6, 0x0F302E)
        dot(66, 142, 6, 0x0F302E)
        dot(108, 168, 8, 0xE9A23B)
    }

    func drawDrone() {
        ellipse(36, 184, 74, 24, 0xFFFFFF, opacity: 0.7)
        ellipse(150, 190, 80, 26, 0xFFFFFF, opacity: 0.85)
        line([(56, 128), (124, 114)], 0x1D3646, width: 6)
        line([(56, 126), (53, 112)], 0x1D3646, width: 4)
        line([(124, 112), (121, 98)], 0x1D3646, width: 4)
        line([(34, 116), (72, 108)], 0x1D3646, width: 3, opacity: 0.6)
        line([(102, 102), (140, 94)], 0x1D3646, width: 3, opacity: 0.6)
        dot(90, 122, 12, 0xE5402B)
        dot(152, 74, 8, 0xE5402B, opacity: 0.25)
        dot(152, 74, 3.5, 0xE5402B)
    }

    func drawLunarLander() {
        for star in Self.stars {
            dot(star.0, star.1, star.2, 0xFFFFFF, opacity: 0.7)
        }
        shape(
            [
                (-1200, 150), (-200, 150), (-60, 118), (0, 136), (30, 124), (56, 134), (84, 112), (112, 126),
                (146, 108), (180, 126), (260, 104), (380, 140),
                (1380, 140), (1380, 400), (-1200, 400),
            ], from: 0x5A689C, to: 0x333F70)
        shape(
            [
                (-1200, 170), (-200, 170), (-40, 158), (20, 164), (44, 158), (134, 158), (156, 150), (180, 160),
                (380, 150), (1380, 150), (1380, 400), (-1200, 400),
            ], from: 0xC9CBD6, to: 0x6F7593)
        flag(50, 136, 158)
        flag(126, 136, 158)
        shape([(83, 117), (97, 117), (90, 146)], 0xFFB547)
        shape([(86, 117), (94, 117), (90, 132)], 0xFFF3C4)
        line([(80, 112), (72, 125), (68, 125)], 0xD9D3FA, width: 2.5)
        line([(100, 112), (108, 125), (112, 125)], 0xD9D3FA, width: 2.5)
        shape([(81, 92), (99, 92), (105, 114), (75, 114)], from: 0xF4F1FF, to: 0x9A8CE4)
        shape([(86, 97), (94, 97), (95.5, 104), (84.5, 104)], 0x1A2450)
        rect(76, 114, 28, 4, 0x5B4FAE)
    }

    func drawCarRacing() {
        let road = Path { path in
            path.move(to: CGPoint(x: -120, y: 260))
            path.addCurve(
                to: CGPoint(x: 88, y: 130), control1: CGPoint(x: 20, y: 206),
                control2: CGPoint(x: 40, y: 134))
            path.addCurve(
                to: CGPoint(x: 300, y: 50), control1: CGPoint(x: 150, y: 126),
                control2: CGPoint(x: 130, y: 84))
            path.addLine(to: CGPoint(x: 1300, y: -150))
        }
        stroke(road, 0xF4F1E8, width: 46)
        stroke(road, 0x4B5058, width: 40)
        stroke(road, 0xF4F1E8, width: 2, opacity: 0.6, dash: [8, 10])
        shape([(74, 120), (98, 117), (107, 122), (108, 131), (101, 139), (77, 142)], 0xE5402B)
        shape([(85, 125), (96, 123), (97, 134), (86, 136)], 0x10182F)
    }

    func drawGeneric() {
        let nodes = [(90.0, 92.0), (90.0, 132.0), (50.0, 154.0), (130.0, 154.0), (90.0, 176.0)]
        for (start, end) in [(0, 1), (1, 2), (1, 3), (1, 4), (2, 4), (3, 4)] {
            line([nodes[start], nodes[end]], 0xFFFFFF, width: 3, opacity: 0.8)
        }
        for node in nodes {
            dot(node.0, node.1, 9, 0xFFFFFF)
            dot(node.0, node.1, 5, 0x24559F)
        }
    }

    private static let stars: [(Double, Double, Double)] = [
        (12, 68, 0.7), (28, 92, 0.5), (47, 78, 0.8), (66, 64, 0.6), (102, 68, 0.8),
        (118, 88, 0.5), (139, 70, 0.8), (152, 46, 0.5), (163, 90, 0.6), (171, 20, 0.7),
        (165, 8, 0.5), (-30, 40, 0.6), (-52, 84, 0.7), (204, 66, 0.7), (226, 30, 0.5),
    ]
}
