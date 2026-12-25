import SwiftUI

struct RunPicture: View {
    let live: LiveRunStage?
    let poster: EnvironmentPoster
    let open: (() -> Void)?

    var body: some View {
        if let open {
            Button(action: open) { picture }
                .buttonStyle(.plain)
                .accessibilityHint("Opens this training run")
        } else {
            picture
        }
    }

    @ViewBuilder
    private var picture: some View {
        if let live {
            live
        } else {
            StagePosterPicture(poster: poster)
        }
    }
}
