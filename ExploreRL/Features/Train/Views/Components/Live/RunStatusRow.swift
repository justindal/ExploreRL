import SwiftUI

struct RunStatusRow: View {
    let text: String
    let isLive: Bool
    let showsToggle: Bool
    let poster: EnvironmentPoster

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                status
                    .lineLimit(1)
                Spacer(minLength: 0)
                toggle
            }
            VStack(alignment: .leading, spacing: 10) {
                status
                toggle
            }
        }
    }

    private var status: some View {
        HStack(spacing: 8) {
            if isLive {
                Circle()
                    .fill(poster.signal)
                    .frame(width: 8, height: 8)
            }
            Text(text)
                .font(.app(.subheadline).weight(.medium))
                .monospacedDigit()
                .opacity(0.85)
        }
    }

    @ViewBuilder
    private var toggle: some View {
        if showsToggle { LiveHeroToggle(poster: poster) }
    }
}
