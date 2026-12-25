import SwiftUI

struct PosterPen {
    let context: GraphicsContext

    func rect(
        _ x: Double, _ y: Double, _ width: Double, _ height: Double, _ color: UInt32,
        radius: Double = 0, opacity: Double = 1
    ) {
        context.fill(
            Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius),
            with: .color(Color(hex: color, opacity: opacity))
        )
    }

    func ellipse(
        _ x: Double, _ y: Double, _ radiusX: Double, _ radiusY: Double, _ color: UInt32,
        opacity: Double = 1
    ) {
        let bounds = CGRect(x: x - radiusX, y: y - radiusY, width: radiusX * 2, height: radiusY * 2)
        context.fill(Path(ellipseIn: bounds), with: .color(Color(hex: color, opacity: opacity)))
    }

    func dot(_ x: Double, _ y: Double, _ radius: Double, _ color: UInt32, opacity: Double = 1) {
        ellipse(x, y, radius, radius, color, opacity: opacity)
    }

    func shape(_ points: [(Double, Double)], _ color: UInt32, opacity: Double = 1) {
        context.fill(path(points, closed: true), with: .color(Color(hex: color, opacity: opacity)))
    }

    func shape(_ points: [(Double, Double)], from top: UInt32, to bottom: UInt32) {
        let shape = path(points, closed: true)
        let bounds = shape.boundingRect
        context.fill(
            shape,
            with: .linearGradient(
                Gradient(colors: [Color(hex: top), Color(hex: bottom)]),
                startPoint: CGPoint(x: bounds.midX, y: bounds.minY),
                endPoint: CGPoint(x: bounds.midX, y: bounds.maxY)
            )
        )
    }

    func line(
        _ points: [(Double, Double)], _ color: UInt32, width: Double, opacity: Double = 1
    ) {
        stroke(path(points, closed: false), color, width: width, opacity: opacity)
    }

    func stroke(
        _ path: Path, _ color: UInt32, width: Double, opacity: Double = 1, dash: [CGFloat] = []
    ) {
        context.stroke(
            path,
            with: .color(Color(hex: color, opacity: opacity)),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash)
        )
    }

    func text(_ string: String, _ x: Double, _ y: Double, size: Double, _ color: UInt32) {
        context.draw(
            Text(verbatim: string)
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(Color(hex: color)),
            at: CGPoint(x: x, y: y)
        )
    }

    func flag(_ x: Double, _ top: Double, _ bottom: Double) {
        line([(x, bottom), (x, top)], 0xFFFFFF, width: 2)
        shape([(x + 1, top), (x + 15, top + 5), (x + 1, top + 10)], 0xFFD84D)
    }

    private func path(_ points: [(Double, Double)], closed: Bool) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            if closed { path.closeSubpath() }
        }
    }
}
