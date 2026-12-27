import SwiftUI

struct RecentRunMenu: View {
    let run: SavedSession
    let actions: RecentRunActions
    let openPlay: OpenPlayAction
    let openWatch: OpenWatchAction

    var body: some View {
        Group {
            Button("Keep Training", systemImage: "play.fill") { actions.load(run) }
            Button("Evaluate", systemImage: "checkmark.circle") { actions.evaluate(run) }
        }
        .disabled(SessionCompatibility.issue(with: run) != nil)
        WatchAgentMenuButton(session: run, openWatch: openWatch)
        RaceAgentMenuButton(session: run, openPlay: openPlay)
        CompareButton { actions.compare(run) }
        SavePresetButton(session: run)
        Divider()
        RecentRunSaveButtons(run: run, actions: actions)
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) { actions.delete(run) }
    }
}

struct RecentRunSaveButtons: View {
    let run: SavedSession
    let actions: RecentRunActions

    var body: some View {
        if let parent = actions.parent(run) {
            Button("Update \(parent.name)", systemImage: "arrow.triangle.2.circlepath") {
                actions.update(run, parent)
            }
            Button("Keep as New", systemImage: "square.and.arrow.down") { actions.keep(run) }
        } else {
            Button("Keep", systemImage: "square.and.arrow.down") { actions.keep(run) }
        }
    }
}
