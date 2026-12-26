import SwiftUI

struct WatchControls: View {
    let vm: WatchViewModel
    let isWide: Bool

    var body: some View {
        if isWide {
            HStack(spacing: 32) {
                picker.frame(maxWidth: 420)
                buttons
            }
        } else {
            VStack(spacing: 16) {
                picker.frame(maxWidth: 520)
                buttons
            }
        }
    }

    @ViewBuilder
    private var picker: some View {
        if !vm.choices.isEmpty {
            WatchVersionPicker(
                versions: vm.versions, shown: vm.shownVersions, onChoose: vm.choose)
        }
    }

    private var buttons: some View {
        HStack(spacing: 22) {
            PlayCircleButton(title: "Restart", symbol: "backward.end.fill", action: vm.replay)
            PlayCircleButton(
                title: mainTitle, symbol: mainSymbol, isProminent: true, action: mainAction
            )
            .keyboardShortcut(.space, modifiers: [])
            PlayCircleButton(title: "New Start", symbol: "shuffle") { vm.startOver() }
        }
    }

    private var mainTitle: String {
        switch vm.phase {
        case .preparing, .playing: "Pause"
        case .paused: "Play"
        case .finished: "Watch Again"
        }
    }

    private var mainSymbol: String {
        switch vm.phase {
        case .preparing, .playing: "pause.fill"
        case .paused: "play.fill"
        case .finished: "arrow.counterclockwise"
        }
    }

    private func mainAction() {
        switch vm.phase {
        case .preparing, .playing: vm.pause()
        case .paused: vm.resume()
        case .finished: vm.replay()
        }
    }
}
