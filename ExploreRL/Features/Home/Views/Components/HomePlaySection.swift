import SwiftUI

struct HomePlaySection: View {
    let play: HomePlay
    var margin = AppLayout.spacing
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.openPlay) private var openPlay

    var body: some View {
        VStack(alignment: .leading, spacing: usesPosters ? 14 : 6) {
            VStack(alignment: .leading, spacing: 4) {
                HomeSectionHeader(title: play.title)
                if let note = play.note {
                    Text(note)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppColor.secondaryInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, margin)
            if usesPosters { cards } else { rows }
        }
    }

    private var cards: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(play.entries) { entry in
                    HomePlayCard(entry: entry) { openPlay(entry.game, against: entry.opponent) }
                }
            }
        }
        .contentMargins(.horizontal, margin, for: .scrollContent)
        .scrollIndicators(.hidden)
    }

    private var rows: some View {
        ForEach(play.entries) { entry in
            HomePlayRow(entry: entry) { openPlay(entry.game, against: entry.opponent) }
        }
        .padding(.horizontal, margin)
    }
}

private struct HomePlayCard: View {
    let entry: HomePlay.Entry
    let onPlay: () -> Void
    @ScaledMetric(relativeTo: .headline) private var width = 168.0

    var body: some View {
        Button(action: onPlay) {
            EnvironmentPosterArt(poster: poster, bottomInset: 52)
                .frame(width: min(width, 280))
                .frame(minHeight: 220)
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(entry.title)
                            .font(.app(.headline))
                            .lineLimit(2)
                        Text(entry.detail)
                            .font(.app(.footnote).weight(.medium))
                            .opacity(0.8)
                    }
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(poster.ink)
                    .padding(16)
                }
                .overlay(alignment: .bottom) {
                    Label(entry.action, systemImage: entry.symbol)
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(Color(hex: 0x10182F))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(.white, in: .capsule)
                        .padding(12)
                }
                .outlinedClip(in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: entry.game.id) }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 26, style: .continuous) }
}

private struct HomePlayRow: View {
    let entry: HomePlay.Entry
    let onPlay: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: entry.game.id))
                .frame(width: 60, height: 60)
                .outlinedClip(in: .rect(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(entry.detail)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PlayCapsuleButton(title: entry.action, action: onPlay)
                .accessibilityLabel("\(entry.action) \(entry.title)")
        }
        .padding(.vertical, 5)
    }
}

extension HomePlay.Entry {
    fileprivate var symbol: String { opponent == nil ? "play.fill" : "flag.checkered" }
}
