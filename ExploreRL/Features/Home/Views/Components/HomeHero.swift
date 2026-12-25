import SwiftUI

struct HomeHero<Bar: View>: View {
    static var sheetOverlap: CGFloat { 36 }

    let headline: HomeHeadline
    let poster: EnvironmentPoster
    var live: LiveRunStage?
    var openRun: (String) -> Void = { _ in }
    @ViewBuilder let bar: Bar
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if horizontalSizeClass == .regular, !dynamicTypeSize.isAccessibilitySize, let live {
                sideBySide(live)
                    .frame(minWidth: 728)
            }
            stacked
        }
        .frame(minHeight: 350)
        .padding(.horizontal, AppLayout.spacing)
        .padding(.bottom, Self.sheetOverlap + 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                poster.background
                    .padding(.top, -1_000)
                if live == nil {
                    EnvironmentPosterArt(poster: poster, bottomInset: 78)
                        .padding(.top, -120)
                }
            }
        }
    }

    private func sideBySide(_ stage: LiveRunStage) -> some View {
        HStack(alignment: .bottom, spacing: 24) {
            VStack(alignment: .leading, spacing: 14) {
                title
                toggle
                Spacer(minLength: 24)
                tintedBar
            }
            .frame(maxWidth: 440, alignment: .leading)
            liveButton(stage)
                .frame(maxWidth: 560)
                .frame(height: 330)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            title
            if let live {
                toggle
                    .padding(.top, 10)
                liveButton(live)
                    .frame(height: horizontalSizeClass == .regular ? 340 : 250)
                    .padding(.vertical, 14)
            } else {
                Spacer(minLength: 190)
            }
            tintedBar
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(headline.title)
                .font(.app(.title).bold())
                .contentTransition(.numericText())
            HStack(spacing: 8) {
                if headline.isLive {
                    Circle()
                        .fill(poster.signal)
                        .frame(width: 8, height: 8)
                }
                Text(headline.detail)
                    .font(.app(.subheadline).weight(.medium))
                    .opacity(0.85)
            }
        }
        .monospacedDigit()
        .foregroundStyle(poster.ink)
        .padding(.horizontal, 8)
        .accessibilityElement(children: .combine)
    }

    private func liveButton(_ stage: LiveRunStage) -> some View {
        Button { openRun(stage.id) } label: { stage }
            .buttonStyle(.plain)
            .accessibilityHint("Opens this training run")
    }

    @ViewBuilder
    private var toggle: some View {
        if live?.showsEnvironment == true {
            LiveHeroToggle(poster: poster)
                .padding(.horizontal, 8)
        }
    }

    private var tintedBar: some View {
        bar
            .environment(\.colorScheme, poster.usesDarkInk ? .light : .dark)
    }
}
