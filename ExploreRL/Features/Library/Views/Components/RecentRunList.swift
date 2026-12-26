import SwiftUI

struct RecentRunList: View {
    static let title = "Recent runs"

    let runs: [SavedSession]
    let actions: RecentRunActions
    @Environment(\.openPlay) private var openPlay
    @Environment(\.openWatch) private var openWatch
    @State private var showsAll = false

    private let collapsedCount = 3

    var body: some View {
        ForEach(showsAll ? runs : Array(runs.prefix(collapsedCount))) { run in
            NavigationLink(value: LibraryRoute.agent(run.id)) { RecentRunRow(run: run) }
                .navigationLinkIndicatorVisibility(.hidden)
                .paperListRow()
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        actions.delete(run)
                    }
                    Button("Keep", systemImage: "square.and.arrow.down") { actions.keep(run) }
                        .tint(AppColor.brand)
                }
                .contextMenu {
                    RecentRunMenu(
                        run: run, actions: actions, openPlay: openPlay, openWatch: openWatch)
                }
        }
        if runs.count > collapsedCount {
            Button(showsAll ? "Show Fewer" : "Show All \(runs.count.formatted())") {
                withAnimation { showsAll.toggle() }
            }
            .buttonStyle(.plain)
            .font(.app(.subheadline).weight(.medium))
            .foregroundStyle(AppColor.brand)
            .frame(minHeight: 32)
            .contentShape(Rectangle())
            .paperListRow()
        }
    }
}

struct RecentRunPanel: View {
    let runs: [SavedSession]
    let actions: RecentRunActions

    var body: some View {
        if !runs.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(RecentRunList.title)
                        .font(.app(.headline))
                        .foregroundStyle(AppColor.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Saved automatically. Keep the ones you like.")
                        .font(.app(.footnote))
                        .foregroundStyle(AppColor.secondaryInk)
                }
                RecentRunList(runs: runs, actions: actions)
            }
            .surfacePanel()
        }
    }
}
