import SwiftUI

struct PracticeSlider: View {
    @Binding var practice: Double
    let onTakeOver: () -> Void
    @State private var isDragging = false

    private static let thumb: CGFloat = 30

    var body: some View {
        VStack(spacing: 6) {
            PracticeCurveLine(practice: practice)
                .padding(.horizontal, Self.thumb / 2 - PracticeCurveLine.inset)
                .frame(height: 64)
            GeometryReader { proxy in track(width: proxy.size.width) }
                .frame(height: 44)
            HStack {
                Text("First try")
                Spacer()
                Text("Trained")
            }
            .font(.app(.footnote).weight(.medium))
            .opacity(0.8)
        }
        .sensoryFeedback(.selection, trigger: isDragging ? Int(practice * 12) : nil) { old, new in
            old != nil && new != nil
        }
        .accessibilityRepresentation {
            Slider(value: spokenPractice, in: 0...1, step: 0.1) { Text("Practice") }
        }
    }

    private func track(width: CGFloat) -> some View {
        let travel = max(1, width - Self.thumb)
        return ZStack(alignment: .leading) {
            Capsule().fill(.primary.opacity(0.16)).frame(height: 8)
            Capsule().fill(.primary)
                .frame(width: Self.thumb / 2 + travel * practice, height: 8)
            Circle()
                .fill(AppColor.prominentFill)
                .overlay { Circle().strokeBorder(.white.opacity(0.9), lineWidth: 3) }
                .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
                .frame(width: Self.thumb, height: Self.thumb)
                .scaleEffect(isDragging ? 1.15 : 1)
                .offset(x: travel * practice)
        }
        .frame(maxHeight: .infinity)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    onTakeOver()
                    isDragging = true
                    practice = min(1, max(0, (drag.location.x - Self.thumb / 2) / travel))
                }
                .onEnded { _ in isDragging = false }
        )
        .animation(.snappy(duration: 0.2), value: isDragging)
    }

    private var spokenPractice: Binding<Double> {
        Binding(
            get: { practice },
            set: {
                onTakeOver()
                practice = $0
            }
        )
    }
}

private struct PracticeCurveLine: View {
    let practice: Double

    static let inset: CGFloat = 6

    var body: some View {
        Canvas { context, size in
            let steps = 120
            let points = (0...steps).map { index in
                let x = Double(index) / Double(steps)
                return CGPoint(
                    x: Self.inset + x * (size.width - Self.inset * 2),
                    y: Self.inset + (1 - PracticeCurve.reward(at: x))
                        * (size.height - Self.inset * 2))
            }
            let shown = points.prefix(Int(practice * Double(steps)) + 1)
            context.stroke(
                Path { $0.addLines(points) }, with: .style(.primary.opacity(0.22)),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 6]))
            context.stroke(
                Path { $0.addLines(Array(shown)) }, with: .style(.primary),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            if let last = shown.last {
                context.fill(
                    Path(ellipseIn: CGRect(x: last.x - 5, y: last.y - 5, width: 10, height: 10)),
                    with: .style(.primary))
            }
        }
        .accessibilityHidden(true)
    }
}
