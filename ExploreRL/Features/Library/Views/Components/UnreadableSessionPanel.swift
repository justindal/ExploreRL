import SwiftUI

struct UnreadableSessionPanel: View {
    let sessions: [UnreadableSession]
    let onShare: (UnreadableSession) -> Void
    let onDelete: (UnreadableSession) -> Void

    var body: some View {
        if !sessions.isEmpty {
            VStack(alignment: .leading, spacing: 20) {
                Text("Can't be opened")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                    .accessibilityAddTraits(.isHeader)
                ForEach(sessions) { session in
                    UnreadableSessionRow(
                        session: session,
                        onShare: { onShare(session) },
                        onDelete: { onDelete(session) })
                }
            }
            .surfacePanel()
        }
    }
}
