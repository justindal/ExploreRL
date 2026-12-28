import SwiftUI

/// A card whose top shows an environment's poster behind a few lines of text.
struct PosterCard<Header: View, Content: View>: View {
    let poster: EnvironmentPoster
    @ViewBuilder let header: Header
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) { header }
                .foregroundStyle(poster.ink)
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 56)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .leading) {
                    PosterCardArt(poster: poster)
                        .allowsHitTesting(false)
                }
                .clipped()
            content
        }
        .background(AppColor.surface)
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .outlined(in: .rect(cornerRadius: 26, style: .continuous))
    }
}

private struct PosterCardArt: View {
    let poster: EnvironmentPoster

    var body: some View {
        GeometryReader { proxy in
            EnvironmentPosterArt(poster: poster)
                .frame(width: proxy.size.width * 1.5, height: proxy.size.height * 1.3)
                .offset(y: proxy.size.height * -0.3)
        }
        .overlay { textBackdrop }
    }

    private var textBackdrop: some View {
        poster.background
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.5), .init(color: .clear, location: 0.7)],
                    startPoint: .leading, endPoint: .trailing)
            }
            .mask {
                LinearGradient(
                    stops: [.init(color: .black, location: 0.62), .init(color: .clear, location: 0.72)],
                    startPoint: .top, endPoint: .bottom)
            }
    }
}
