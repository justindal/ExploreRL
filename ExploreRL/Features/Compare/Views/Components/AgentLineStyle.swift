import Charts
import SwiftUI

extension AgentSlot {
    var color: Color {
        switch self {
        case .first: AppColor.brand
        case .second: AppColor.secondLine
        }
    }

    var stroke: StrokeStyle {
        switch self {
        case .first: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        case .second: StrokeStyle(lineWidth: 3, lineCap: .butt, lineJoin: .round, dash: [8, 4])
        }
    }

    var symbol: BasicChartSymbolShape {
        switch self {
        case .first: .circle
        case .second: .diamond
        }
    }

    var lineDescription: String {
        switch self {
        case .first: "Solid line"
        case .second: "Dashed line"
        }
    }
}

struct AgentLineKey: View {
    let slot: AgentSlot
    @ScaledMetric(relativeTo: .subheadline) private var width = 34.0

    var body: some View {
        ZStack(alignment: .trailing) {
            Line()
                .stroke(slot.color, style: slot.stroke)
            slot.symbol
                .fill(slot.color)
                .frame(width: width * 0.3, height: width * 0.3)
        }
        .frame(width: width, height: width * 0.3)
        .accessibilityHidden(true)
    }

    private nonisolated struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path {
                $0.move(to: CGPoint(x: rect.minX, y: rect.midY))
                $0.addLine(to: CGPoint(x: rect.maxX - rect.height / 2, y: rect.midY))
            }
        }
    }
}
