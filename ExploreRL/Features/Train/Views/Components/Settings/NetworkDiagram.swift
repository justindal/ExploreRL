import SwiftUI

struct NetworkDiagram: View {
    let shape: NetworkShape
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let spacing = 19.0
    private let nodeSize = 12.0

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                ZStack {
                    connections
                        .id(shape)
                        .transition(.opacity)
                    ForEach(nodes(in: proxy.size)) { node in
                        Circle()
                            .fill(node.isEnd ? AppColor.secondaryInk : AppColor.brand)
                            .frame(width: nodeSize, height: nodeSize)
                            .position(node.position)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .frame(height: 158)
            labels
        }
        .animation(reduceMotion ? nil : .snappy, value: shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Network")
        .accessibilityValue(shape.summary)
    }

    private var connections: some View {
        Canvas { context, size in
            var path = Path()
            let columns = shape.columns
            for index in columns.indices.dropLast() {
                for start in 0..<columns[index].nodes {
                    for end in 0..<columns[index + 1].nodes {
                        path.move(to: position(of: start, in: index, size: size))
                        path.addLine(to: position(of: end, in: index + 1, size: size))
                    }
                }
            }
            context.stroke(path, with: .color(AppColor.brand.opacity(0.16)), lineWidth: 1)
        }
    }

    private var labels: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(shape.columns) { column in
                VStack(spacing: 1) {
                    if let count = column.count {
                        Text(count, format: .number)
                            .font(.app(.subheadline).bold())
                            .foregroundStyle(AppColor.ink)
                            .contentTransition(.numericText(value: Double(count)))
                    }
                    Text(column.caption)
                        .font(.app(.footnote))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            }
        }
        .monospacedDigit()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private struct Node: Identifiable {
        struct ID: Hashable {
            let column: NetworkShape.Column.Kind
            let index: Int
        }

        let id: ID
        let position: CGPoint

        var isEnd: Bool { id.column == .input || id.column == .output }
    }

    private func nodes(in size: CGSize) -> [Node] {
        shape.columns.enumerated().flatMap { column, item in
            (0..<item.nodes).map { index in
                Node(
                    id: .init(column: item.id, index: index),
                    position: position(of: index, in: column, size: size))
            }
        }
    }

    private func position(of node: Int, in column: Int, size: CGSize) -> CGPoint {
        let columns = shape.columns
        let offset = Double(node) - Double(columns[column].nodes - 1) / 2
        return CGPoint(
            x: (Double(column) + 0.5) * size.width / Double(columns.count),
            y: size.height / 2 + offset * spacing)
    }
}
