import SwiftUI

struct MetricSparkline: View {
    let trend: MetricTrend

    var body: some View {
        SparklineShape(heights: trend.heights)
            .stroke(AppColor.brand, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .background {
                SparklineShape(heights: trend.heights, isFilled: true)
                    .fill(
                        .linearGradient(
                            colors: [AppColor.brand.opacity(0.18), AppColor.brand.opacity(0)],
                            startPoint: .top, endPoint: .bottom))
            }
            .accessibilityHidden(true)
    }
}

nonisolated private struct SparklineShape: Shape {
    let heights: [Double]
    var isFilled = false

    func path(in rect: CGRect) -> Path {
        let line = rect.insetBy(dx: 1, dy: 2)
        let values = heights.count == 1 ? heights + heights : heights
        guard values.count > 1 else { return Path() }
        var path = Path()
        path.addLines(
            values.enumerated().map { index, height in
                CGPoint(
                    x: line.minX + line.width * Double(index) / Double(values.count - 1),
                    y: line.maxY - line.height * height)
            })
        if isFilled {
            path.addLine(to: CGPoint(x: line.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: line.minX, y: rect.maxY))
            path.closeSubpath()
        }
        return path
    }
}
