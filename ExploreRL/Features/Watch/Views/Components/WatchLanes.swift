import SwiftUI

struct WatchLanes<Picture: View>: View {
    let lanes: [WatchLane]
    let isWide: Bool
    var spacing = 16.0
    @ViewBuilder let picture: (WatchFrame) -> Picture

    var body: some View {
        let layout =
            isWide
            ? AnyLayout(HStackLayout(spacing: spacing * 1.5))
            : AnyLayout(VStackLayout(spacing: spacing))
        layout {
            ForEach(lanes) { WatchLaneView(lane: $0, ratio: ratio, picture: picture) }
        }
    }

    private var ratio: Double {
        guard let picture = lanes.lazy.compactMap(\.frame).first?.picture else { return 1.5 }
        let size = EnvSnapshotView.size(of: picture)
        return size.width / size.height
    }
}
