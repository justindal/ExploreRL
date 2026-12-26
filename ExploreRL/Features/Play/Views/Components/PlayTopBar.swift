import SwiftUI

struct PlayTopBar: View {
    let title: String
    let canPause: Bool
    let onPause: () -> Void
    let onClose: () -> Void
    @Environment(\.playPalette) private var palette

    var body: some View {
        HStack {
            button("Close", symbol: "xmark", action: onClose)
                .keyboardShortcut(.cancelAction)
            Spacer()
            Text(title)
                .font(.app(.headline))
                .foregroundStyle(palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            button("Pause", symbol: "pause.fill", action: onPause)
                .opacity(canPause ? 1 : 0)
                .disabled(!canPause)
                .accessibilityHidden(!canPause)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func button(
        _ title: String, symbol: String, action: @escaping () -> Void
    ) -> some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(palette.ink)
            .frame(width: 44, height: 44)
            .background(palette.fill, in: .circle)
            .contentShape(.circle)
            .buttonStyle(.plain)
            .help(title)
    }
}
