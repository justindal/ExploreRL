import SwiftUI

struct PlayTopBar: View {
    let title: String
    let canPause: Bool
    let onPause: () -> Void
    let onClose: () -> Void
    @Environment(\.playPalette) private var palette

    var body: some View {
        HStack {
            PlayCircleButton(title: "Close", symbol: "xmark", action: onClose)
                .keyboardShortcut(.cancelAction)
            Spacer()
            Text(title)
                .font(.app(.headline))
                .foregroundStyle(palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            PlayCircleButton(title: "Pause", symbol: "pause.fill", action: onPause)
                .opacity(canPause ? 1 : 0)
                .disabled(!canPause)
                .accessibilityHidden(!canPause)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
