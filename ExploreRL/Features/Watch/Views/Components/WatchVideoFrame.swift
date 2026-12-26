import Gymnazo
import SwiftUI

nonisolated struct WatchImage: Sendable {
    let image: CGImage
}

/// One frame of the video that people share.
struct WatchVideoFrame: View {
    let title: String
    let lanes: [WatchLane]
    @Environment(\.playPalette) private var palette

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.app(.title2).bold())
                Text("Same start, more training")
                    .font(.app(.footnote).weight(.medium))
                    .foregroundStyle(palette.secondaryInk)
            }
            WatchLanes(lanes: lanes, isWide: false, spacing: 14) { WatchVideoPicture(frame: $0) }
            Text("ExploreRL")
                .font(.app(.caption).weight(.semibold))
                .foregroundStyle(palette.secondaryInk)
        }
        .foregroundStyle(palette.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 18)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
    }
}

private struct WatchVideoPicture: View {
    let frame: WatchFrame

    var body: some View {
        switch frame.picture {
        case let picture as WatchImage:
            Image(decorative: picture.image, scale: 1)
                .resizable()
        case let snapshot as CarRacingSnapshot:
            FixedSizeEnvWrapper(baseSize: EnvSnapshotView.size(of: snapshot)) {
                CarRacingView(snapshot: snapshot)
            }
            .environment(\.isStagePreview, true)
            .environment(\.previewMaximumScale, .infinity)
            .environment(\.previewMaximumHeight, .infinity)
        default:
            WatchPicture(frame: frame)
        }
    }
}
