import SwiftUI

struct OnboardingChoicePage: View {
    @Binding var pick: FirstEnvironment
    let isLeaving: Bool
    let result: OnboardingResult
    let onFinish: (OnboardingResult) -> Void
    @Namespace private var cards
    @Environment(\.onboardingIsWide) private var isWide

    private static let navigationBarHeight: CGFloat = 54

    var body: some View {
        ZStack(alignment: .top) {
            if showsSettledCard {
                StageBanner(poster: pick.poster) { StagePosterPicture(poster: pick.poster) }
                    .matchedGeometryEffect(id: pick, in: cards)
                    .padding(.horizontal, StageCard.margin)
                    .padding(.top, Self.navigationBarHeight + StageCard.topGap)
            } else {
                choices
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var showsSettledCard: Bool { isLeaving && result.environmentID != nil && !isWide }

    private var choices: some View {
        OnboardingLayout(fillsPictureWidth: true) {
            FirstEnvironmentCarousel(pick: $pick, namespace: cards)
        } text: {
            OnboardingText(
                title: "What should it learn first?",
                detail: "You can train every other environment later.")
        } controls: {
            VStack(spacing: 4) {
                Button { onFinish(result) } label: { mainLabel }
                    .buttonStyle(.capsuleAction)
                    .keyboardShortcut(.defaultAction)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) { otherChoices }
                    VStack(spacing: 0) { otherChoices }
                }
            }
        }
    }

    @ViewBuilder
    private var mainLabel: some View {
        if case .train = result {
            Label("Start training", systemImage: "play.fill")
        } else {
            Text("Open \(pick.title)")
        }
    }

    @ViewBuilder
    private var otherChoices: some View {
        Button("See all environments") { onFinish(.environments) }
            .buttonStyle(.onboardingLink)
        Button("Not now") { onFinish(.home) }
            .buttonStyle(.onboardingLink)
    }
}
