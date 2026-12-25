import SwiftUI

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 4
    var color = AppColor.brand
    var isWorking = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(0.14), lineWidth: lineWidth)
            if isWorking {
                WorkingArc(lineWidth: lineWidth, color: color)
                    .transition(.opacity)
            } else {
                Circle()
                    .trim(from: 0, to: min(1, max(0, progress)))
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isWorking)
        .padding(lineWidth / 2)
        .accessibilityHidden(true)
    }
}

private struct WorkingArc: View {
    let lineWidth: CGFloat
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            if reduceMotion {
                Circle()
                    .stroke(color, lineWidth: lineWidth)
                    .opacity(0.6 + 0.3 * sin(time * 2))
            } else {
                arc.rotationEffect(.degrees((time / 1.1).truncatingRemainder(dividingBy: 1) * 360))
            }
        }
    }

    private var arc: some View {
        Circle()
            .trim(from: 0.05, to: 0.6)
            .stroke(
                AngularGradient(
                    stops: [
                        .init(color: color.opacity(0), location: 0.05),
                        .init(color: color, location: 0.6),
                    ],
                    center: .center),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }
}

#Preview {
    HStack(spacing: 24) {
        ProgressRing(progress: 0.4)
        ProgressRing(progress: 0.4, isWorking: true)
    }
    .frame(height: 60)
    .padding()
}
