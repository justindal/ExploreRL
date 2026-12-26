import SwiftUI

struct PlayCircleButton: View {
    let title: String
    let symbol: String
    var isProminent = false
    let action: () -> Void
    @Environment(\.playPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: isProminent ? 21 : 16, weight: .semibold))
            .foregroundStyle(isProminent ? palette.background : palette.ink)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: side, height: side)
            .background(isProminent ? palette.ink : palette.fill, in: .circle)
            .contentShape(.circle)
            .buttonStyle(.plain)
            .opacity(isEnabled ? 1 : 0.4)
            .help(title)
    }

    private var side: Double { isProminent ? 58 : 44 }
}
