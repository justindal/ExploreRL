import SwiftUI

struct LearningLoopArt: View {
    private let colors: [UInt32] = [0x2A2158, 0xE5402B, 0xFFD84D]

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2 - 12
            for (index, color) in colors.enumerated() {
                let start = -90.0 + Double(index) * 120
                let arc = Path { path in
                    path.addArc(
                        center: center, radius: radius, startAngle: .degrees(start + 28),
                        endAngle: .degrees(start + 92), clockwise: false)
                }
                context.stroke(
                    arc, with: .color(Color(hex: 0x8F7BDB)),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round))
                let angle = Angle.degrees(start).radians
                let dot = CGPoint(
                    x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                context.fill(
                    Path(ellipseIn: CGRect(x: dot.x - 11, y: dot.y - 11, width: 22, height: 22)),
                    with: .color(Color(hex: color)))
            }
        }
        .accessibilityHidden(true)
    }
}
