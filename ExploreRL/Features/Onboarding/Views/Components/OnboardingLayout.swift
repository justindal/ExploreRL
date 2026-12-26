import SwiftUI

struct OnboardingLayout<Picture: View, Message: View, Controls: View>: View {
    var fillsPictureWidth = false
    @ViewBuilder let picture: Picture
    @ViewBuilder let text: Message
    @ViewBuilder let controls: Controls
    @Environment(\.onboardingIsWide) private var isWide
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if isWide {
            HStack(spacing: 40) {
                VStack(alignment: .leading, spacing: 28) {
                    fitting { text }
                    controls
                }
                .frame(maxWidth: 420)
                .padding(.leading, 40)
                picture
                    .padding(.trailing, fillsPictureWidth ? 0 : 40)
                    .frame(maxWidth: .infinity, maxHeight: 520)
            }
            .padding(.top, OnboardingBar.height)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 20) {
                fitting {
                    VStack(alignment: .leading, spacing: 24) {
                        picture
                            .padding(.horizontal, fillsPictureWidth ? 0 : StageCard.margin)
                            .frame(
                                maxWidth: .infinity, minHeight: pictureHeight, idealHeight: pictureHeight,
                                maxHeight: .infinity)
                        text
                            .padding(.horizontal, 24)
                            .frame(maxWidth: 560)
                            .frame(maxWidth: .infinity)
                    }
                }
                controls
                    .padding(.horizontal, 24)
                    .frame(maxWidth: 560)
            }
            .padding(.top, OnboardingBar.height)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
        }
    }

    private var pictureHeight: CGFloat {
        fillsPictureWidth && dynamicTypeSize.isAccessibilitySize ? 460 : 220
    }

    private func fitting(@ViewBuilder _ content: () -> some View) -> some View {
        let content = content()
        return ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }
}
