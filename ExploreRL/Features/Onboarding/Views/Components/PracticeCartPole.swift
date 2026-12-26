import SwiftUI

struct PracticeCartPole: View {
    let practice: Double
    @State private var run = PracticeRun()
    @State private var lastFrame: Date?
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        TimelineView(.animation(paused: reducesMotion)) { timeline in
            CartPoleDrawing(run: reducesMotion ? .pose(practice: practice) : run)
                .onChange(of: timeline.date) { _, date in
                    run.advance(
                        by: date.timeIntervalSince(lastFrame ?? date), practice: practice)
                    lastFrame = date
                }
        }
        .background(EnvironmentPoster.cartPole.background)
        .accessibilityElement()
        .accessibilityLabel(
            practice > 0.85 ? "The cart balances the pole" : "The pole keeps falling over")
    }
}

private struct CartPoleDrawing: View {
    let run: PracticeRun

    var body: some View {
        Canvas { context, size in
            let scale = size.height / 160
            context.translateBy(x: size.width / 2, y: size.height * 0.74)
            context.scaleBy(x: scale, y: scale)
            let pen = PosterPen(context: context)
            let cart = run.position * 46
            let tip = (cart + sin(run.angle) * 74, -14 - cos(run.angle) * 74)
            pen.rect(-1200, 14, 2400, 400, 0xD9902F)
            pen.line([(-1200, 14), (1200, 14)], 0x3A2408, width: 2)
            pen.line([(cart, -14), tip], 0xFFF4DC, width: 9)
            pen.rect(cart - 29, -18, 58, 28, 0x3A2408, radius: 5)
            pen.dot(cart, -12, 5, 0xF2B653)
        }
    }
}
