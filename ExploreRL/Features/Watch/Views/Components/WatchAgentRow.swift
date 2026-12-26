import SwiftUI

struct WatchAgentRow: View {
    let session: SavedSession
    @Environment(\.openWatch) private var openWatch

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(AppColor.brand)
                .frame(width: 44, height: 44)
                .background(AppColor.brand.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Watch it learn")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text("Early on, midway and now")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PlayCapsuleButton(title: "Watch") { openWatch(session) }
                .disabled(SessionCompatibility.issue(with: session) != nil)
                .accessibilityLabel("Watch it learn")
        }
        .surfacePanel(padding: 14)
    }
}

struct WatchAgentMenuButton: View {
    let session: SavedSession
    let openWatch: OpenWatchAction

    var body: some View {
        if session.canBeWatched() {
            Button("Watch It Learn", systemImage: "square.stack.3d.up") { openWatch(session) }
                .disabled(SessionCompatibility.issue(with: session) != nil)
        }
    }
}
