import SwiftUI

struct EvaluateSessionRow: View {
    let session: SavedSession
    let onEvaluate: () -> Void

    var body: some View {
        Button(action: onEvaluate) {
            SavedSessionRow(session: session, showsPlayBadge: true)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens evaluation settings")
        .swipeActions(edge: .trailing) {
            Button {
                onEvaluate()
            } label: {
                Label("Evaluate", systemImage: "play.fill")
            }
            .tint(AppColor.brand)
        }
        .contextMenu {
            Button {
                onEvaluate()
            } label: {
                Label("Evaluate", systemImage: "play.fill")
            }
        }
    }
}
