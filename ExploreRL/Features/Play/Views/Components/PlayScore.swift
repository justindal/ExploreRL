import SwiftUI

struct PlayScore: View {
    let name: String
    let score: Int
    let detail: String
    var size = 44.0
    var isRow = false
    @Environment(\.playPalette) private var palette

    var body: some View {
        Group {
            if isRow {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        nameText
                        detailText
                    }
                    Spacer()
                    scoreText
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    nameText
                    scoreText
                    detailText
                }
            }
        }
        .foregroundStyle(palette.ink)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .combine)
    }

    private var nameText: some View {
        Text(name)
            .font(.app(.headline))
            .lineLimit(1)
    }

    private var scoreText: some View {
        Text(score, format: .number)
            .font(.system(size: size, weight: .bold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText(value: Double(score)))
            .animation(.snappy(duration: 0.2), value: score)
    }

    private var detailText: some View {
        Text(detail)
            .font(.app(.footnote).weight(.medium))
            .foregroundStyle(palette.secondaryInk)
            .monospacedDigit()
            .lineLimit(1)
    }
}
