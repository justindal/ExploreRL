import SwiftUI

struct WatchPicture: View {
    let frame: WatchFrame

    var body: some View {
        EnvSnapshotView(snapshot: frame.picture)
            .environment(\.isStagePreview, true)
            .environment(\.showsPreviewHUD, false)
            .environment(\.previewMaximumScale, .infinity)
            .environment(\.previewMaximumHeight, .infinity)
    }
}
