import SwiftUI

struct WatchView: View {
    @State private var vm: WatchViewModel
    @State private var size = CGSize.zero
    @Environment(\.dismiss) private var dismiss
    @Environment(\.usesPosters) private var usesPosters

    init(session: SavedSession) {
        self.init(vm: WatchViewModel(session: session))
    }

    init(vm: WatchViewModel) {
        _vm = State(initialValue: vm)
    }

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: isShort ? 8 : 16) {
                topBar
                WatchLanes(lanes: vm.lanes, isWide: isWide, spacing: isShort ? 10 : 16) {
                    WatchPicture(frame: $0)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                WatchControls(vm: vm, isWide: isWide)
            }
            .padding(.horizontal, isWide ? 28 : 16)
            .padding(.vertical, isWide && !isShort ? 16 : 8)
            .frame(maxWidth: 1500)
        }
        .environment(\.playPalette, palette)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        #if os(iOS)
            .modifier(PlayActivity(onChange: vm.setActive))
            .modify { view in
                if let colorScheme = palette.colorScheme {
                    view.statusBarColorScheme(colorScheme)
                } else {
                    view
                }
            }
        #endif
        .task { await vm.open() }
        .onDisappear { vm.close() }
    }

    private var topBar: some View {
        HStack {
            PlayCircleButton(title: "Close", symbol: "xmark") { dismiss() }
                .keyboardShortcut(.cancelAction)
            VStack(spacing: 1) {
                Text("Watch it learn")
                    .font(.app(.headline))
                    .accessibilityAddTraits(.isHeader)
                Text(vm.session.name)
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(palette.secondaryInk)
            }
            .foregroundStyle(palette.ink)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            PlayCircleButton(title: "Close", symbol: "xmark") {}
                .hidden()
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private var isWide: Bool { size.width > size.height && size.width >= 560 }

    private var isShort: Bool { isWide && size.height < 500 }

    private var palette: PlayPalette {
        PlayPalette(environmentID: vm.session.environmentID, usesPosters: usesPosters)
    }
}
