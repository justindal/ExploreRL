import SwiftUI

struct HomeLessonCard: View {
    let lesson: HomeLesson
    let index: Int
    @ScaledMetric(relativeTo: .headline) private var width = 218.0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            art
                .frame(width: 64, height: 64)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Spacer(minLength: 12)
            Text(lesson.item.title)
                .font(.app(.headline))
            Text(lesson.reason)
                .font(.app(.footnote).weight(.medium))
                .opacity(0.8)
                .lineLimit(2, reservesSpace: true)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(palette.ink)
        .padding(18)
        .frame(width: min(width, 300))
        .frame(minHeight: 176)
        .background(palette.background, in: .rect(cornerRadius: 26, style: .continuous))
        .contentShape(.rect(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var art: some View {
        if lesson.item == .rlLoop {
            LearningLoopArt()
        } else {
            Image(systemName: symbol)
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(palette.ink.opacity(0.75))
                .accessibilityHidden(true)
        }
    }

    private var symbol: String {
        switch lesson.item {
        case .qLearning, .sarsa: "tablecells"
        case .dqn, .neuralNetworks: "point.3.connected.trianglepath.dotted"
        case .replay: "arrow.trianglehead.counterclockwise"
        case .returns: "chart.line.uptrend.xyaxis"
        case .exploration, .multiArmedBandits: "dice"
        default: "book.pages"
        }
    }

    private var palette: (background: Color, ink: Color) {
        let palettes: [(Color, Color)] = [
            (Color(hex: 0xDED6FB), Color(hex: 0x2A2158)), (Color(hex: 0xCDEBDD), Color(hex: 0x123B2C)),
            (Color(hex: 0xFBDCCB), Color(hex: 0x4A2113)), (Color(hex: 0xD3E5FA), Color(hex: 0x14305A)),
        ]
        return palettes[index % palettes.count]
    }
}
