import SwiftUI

struct WelcomeArtwork: View {
    let scene: EnvironmentPoster
    let isOpen: Bool
    let iconFrame: CGRect
    @Environment(\.onboardingIsWide) private var isWide
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GeometryReader { proxy in
            let screen = CGRect(origin: .zero, size: proxy.size)
            let isExpanded = isOpen || reducesMotion
            let window = isExpanded ? screen : iconFrame
            ZStack {
                AppColor.paper
                pictures(in: proxy.size)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .frame(width: window.width, height: window.height)
                    .overlay {
                        if !reducesMotion { icon }
                    }
                    .clipShape(
                        .rect(
                            cornerRadius: isExpanded ? 0 : WelcomeIcon.cornerRadius,
                            style: .continuous)
                    )
                    .shadow(color: .black.opacity(isExpanded ? 0 : 0.25), radius: 18, y: 10)
                    .opacity(reducesMotion && !isOpen ? 0 : 1)
                    .position(x: window.midX, y: window.midY)
                if reducesMotion {
                    icon
                        .frame(width: iconFrame.width, height: iconFrame.height)
                        .clipShape(.rect(cornerRadius: WelcomeIcon.cornerRadius, style: .continuous))
                        .position(x: iconFrame.midX, y: iconFrame.midY)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var icon: some View {
        WelcomeIcon()
            .animation(.smooth(duration: 0.35).delay(isOpen ? 0.05 : 0.25)) {
                $0.opacity(isOpen ? 0 : 1)
            }
    }

    private func pictures(in size: CGSize) -> some View {
        ZStack {
            EnvironmentPosterArt(
                poster: scene, bottomInset: textHeight(in: size.height), fillsSky: true
            )
            .overlay {
                if !isWide, scene != .cartPole || usesLargeText { textBackground }
            }
            .id(scene)
            .transition(.opacity)
        }
        .frame(width: size.width * (isWide ? 1.4 : 1), height: size.height)
        .frame(width: size.width, alignment: .leading)
        .clipped()
    }

    private var usesLargeText: Bool { dynamicTypeSize.isAccessibilitySize }

    private func textHeight(in height: Double) -> Double {
        guard !isWide else { return 0 }
        return height * (usesLargeText ? 0.6 : 0.36)
    }

    private var textBackground: some View {
        LinearGradient(
            stops: [
                .init(color: scene.background.opacity(0), location: usesLargeText ? 0.4 : 0.56),
                .init(color: scene.background, location: usesLargeText ? 0.55 : 0.76),
            ],
            startPoint: .top, endPoint: .bottom)
    }
}
