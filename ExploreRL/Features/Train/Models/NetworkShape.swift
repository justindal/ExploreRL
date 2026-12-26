import Foundation

struct NetworkShape: Hashable {
    struct Column: Equatable, Identifiable {
        enum Kind: Hashable {
            case input
            case layer(Int)
            case output
        }

        let id: Kind
        let count: Int?
        let caption: String
        let nodes: Int
    }

    struct End: Hashable {
        let count: Int?
        let singular: String
        let plural: String

        var caption: String { count == 1 ? singular : plural }
    }

    let input: End
    let layers: [Int]
    let output: End

    var columns: [Column] {
        let isCrowded = layers.count > 4
        return [Column(id: .input, count: input.count, caption: input.caption, nodes: endNodes(input))]
            + layers.enumerated().map { index, size in
                Column(
                    id: .layer(index), count: size,
                    caption: isCrowded ? "\(index + 1)" : "layer \(index + 1)",
                    nodes: Self.nodes(for: size))
            }
            + [Column(id: .output, count: output.count, caption: output.caption, nodes: endNodes(output))]
    }

    var summary: String {
        let sizes = layers.map { $0.formatted() }.formatted(.list(type: .and))
        let hidden = layers.count == 1 ? "one layer of \(sizes)" : "layers of \(sizes)"
        return [describe(input), hidden, describe(output)].joined(separator: ", ")
    }

    static func nodes(for size: Int) -> Int {
        min(max(Int(log2(Double(max(size, 1))).rounded()) - 1, 2), 8)
    }

    private func endNodes(_ end: End) -> Int { min(max(end.count ?? 3, 1), 5) }

    private func describe(_ end: End) -> String {
        end.count.map { "\($0.formatted()) \(end.caption)" } ?? end.caption
    }
}
