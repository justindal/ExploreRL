import Charts
import SwiftUI

struct SettingCurveChart: View {
    let curve: SettingCurve

    var body: some View {
        VStack(spacing: 4) {
            chart
                .frame(height: 140)
            axis
        }
        .padding(.horizontal, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
    }

    private var chart: some View {
        Chart {
            ForEach(curve.points) { point in
                AreaMark(
                    x: .value("Position", point.position), yStart: .value("Floor", 0),
                    yEnd: .value("Value", point.value)
                )
                .foregroundStyle(
                    .linearGradient(
                        colors: [AppColor.brand.opacity(0.25), AppColor.brand.opacity(0)],
                        startPoint: .top, endPoint: .bottom))
                LineMark(
                    x: .value("Position", point.position), y: .value("Value", point.value)
                )
                .foregroundStyle(AppColor.brand)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            ForEach(curve.marks) { mark in
                PointMark(
                    x: .value("Position", mark.point.position),
                    y: .value("Value", mark.point.value)
                )
                .symbolSize(90)
                .foregroundStyle(AppColor.brand)
                .annotation(position: annotationPosition(mark), spacing: 4) {
                    Text(mark.value)
                        .font(.app(.footnote).weight(.semibold))
                        .foregroundStyle(AppColor.ink)
                        .monospacedDigit()
                }
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartXScale(domain: 0...curve.length, range: .plotDimension(padding: 6))
        .chartYScale(domain: 0...(curve.top * 1.25))
    }

    private var axis: some View {
        HStack {
            Text("Start")
            Spacer()
            Text(curve.lengthTitle)
        }
        .overlay {
            GeometryReader { proxy in
                if let middle = curve.marks.last, !middle.position.isEmpty {
                    let share = middle.point.position / curve.length
                    if share > 0.18, share < 0.62 {
                        Text(middle.position)
                            .fixedSize()
                            .position(x: 6 + share * (proxy.size.width - 12), y: proxy.size.height / 2)
                    }
                }
            }
        }
        .font(.app(.footnote))
        .foregroundStyle(AppColor.secondaryInk)
        .monospacedDigit()
    }

    private func annotationPosition(_ mark: SettingCurve.Mark) -> AnnotationPosition {
        let share = mark.point.position / curve.length
        return share < 0.1 ? .topTrailing : share > 0.9 ? .topLeading : .top
    }

    private var description: String {
        let ends = curve.marks.map(\.value).joined(separator: " to ")
        return "\(ends) over \(curve.lengthTitle)"
    }
}
