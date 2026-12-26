import Gymnazo
import SwiftUI

struct FlappyBirdGeometry {
    static let birdX = 0.25
    static let birdSize = CGSize(width: 0.06, height: 0.05)
    static let pipeWidth = 0.12
    static let gapHeight = 0.3
    static let distancePerStep = 0.4 / 30

    static func touchesAnything(_ snapshot: FlappyBirdSnapshot) -> Bool {
        let y = Double(snapshot.birdY)
        let (bottom, top) = (y - birdSize.height / 2, y + birdSize.height / 2)
        if bottom <= 0 || top >= 1 { return true }
        return snapshot.pipes.contains { pipe in
            abs(Double(pipe.x) - birdX) <= (birdSize.width + pipeWidth) / 2
                && (bottom <= Double(pipe.gapY) - gapHeight / 2
                    || top >= Double(pipe.gapY) + gapHeight / 2)
        }
    }
}

struct FlappyBirdBoard: View {
    let previous: FlappyBirdSnapshot
    let current: FlappyBirdSnapshot
    let progress: Double
    let steps: Int

    var body: some View {
        Canvas { context, size in
            let scale = CGSize(width: size.width / 600, height: size.height / 400)
            drawSky(context, size: size)
            drawPipes(context, size: size, scale: scale)
            drawGround(context, size: size, scale: scale)
            drawBird(context, size: size, scale: scale)
        }
        .background(Color(hex: 0x9ED8E8))
        .accessibilityLabel("Flappy Bird, \(current.score) pipes passed")
    }

    private var distance: Double {
        max(0, Double(steps) - 1 + progress) * FlappyBirdGeometry.distancePerStep
    }

    private func drawSky(_ context: GraphicsContext, size: CGSize) {
        let unit = min(size.width, size.height) / 400
        for (x, y, scale) in [(0.15, 0.18, 1.0), (0.62, 0.11, 0.8), (1.05, 0.25, 1.15)] {
            let drifted = (x - distance * 0.15).truncatingRemainder(dividingBy: 1.4)
            var cloud = context
            cloud.opacity = 0.55
            cloud.translateBy(
                x: (drifted < -0.2 ? drifted + 1.4 : drifted) * size.width, y: y * size.height)
            cloud.scaleBy(x: unit * scale, y: unit * scale)
            cloud.drawLayer { layer in
                let pen = PosterPen(context: layer)
                pen.ellipse(0, 0, 34, 13, 0xFFFFFF)
                pen.ellipse(-14, -9, 16, 13, 0xFFFFFF)
                pen.ellipse(10, -12, 20, 16, 0xFFFFFF)
            }
        }
    }

    private func drawPipes(_ context: GraphicsContext, size: CGSize, scale: CGSize) {
        let pen = PosterPen(context: context)
        let width = FlappyBirdGeometry.pipeWidth * size.width
        let lip = 22 * scale.height
        for (index, pipe) in current.pipes.enumerated() {
            let x = pipeX(index, pipe) * size.width - width / 2
            let gap = Double(pipe.gapY)
            let top = (1 - gap - FlappyBirdGeometry.gapHeight / 2) * size.height
            let bottom = (1 - gap + FlappyBirdGeometry.gapHeight / 2) * size.height
            pen.rect(x, 0, width, top, 0x3F9152)
            pen.rect(x, bottom, width, size.height - bottom, 0x3F9152)
            for y in [top - lip, bottom] {
                pen.rect(x - 3, y, width + 6, lip, 0x2F7040, radius: 5)
            }
        }
    }

    private func pipeX(_ index: Int, _ pipe: FlappyBirdPipeSnapshot) -> Double {
        let end = Double(pipe.x)
        guard previous.pipes.indices.contains(index) else { return end }
        let start = Double(previous.pipes[index].x)
        return start < end ? end : start + (end - start) * progress
    }

    private func drawGround(_ context: GraphicsContext, size: CGSize, scale: CGSize) {
        let pen = PosterPen(context: context)
        let height = 16 * scale.height
        pen.rect(0, size.height - height, size.width, height, 0xE3CD8D)
        let gap = 0.08
        let offset = distance.truncatingRemainder(dividingBy: gap)
        for x in stride(from: -offset, to: 1, by: gap) {
            pen.rect(
                x * size.width, size.height - height, gap / 2 * size.width, height * 0.3, 0xCDB473)
        }
    }

    private func drawBird(_ context: GraphicsContext, size: CGSize, scale: CGSize) {
        let start = Double(previous.birdY)
        let height = start + (Double(current.birdY) - start) * progress
        var bird = context
        bird.translateBy(x: FlappyBirdGeometry.birdX * size.width, y: (1 - height) * size.height)
        bird.rotate(by: .radians(-max(-0.6, min(0.45, Double(current.birdVelocity) * 0.8))))
        bird.scaleBy(x: scale.width, y: scale.height * 0.9)
        let pen = PosterPen(context: bird)
        pen.ellipse(0, 0, 19, 14, 0xF6C22F)
        pen.shape([(15, -5), (30, 1), (15, 6)], 0xE5702B)
        pen.dot(8, -5, 5.5, 0xFFFFFF)
        pen.dot(9.8, -5, 2.6, 0x10182F)
        pen.ellipse(-8, current.birdVelocity > 0 ? 6 : 1, 9, 6, 0xFFF3C4)
    }
}
