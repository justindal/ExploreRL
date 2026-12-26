import SwiftUI

struct FirstEnvironmentCarousel: View {
    @Binding var pick: FirstEnvironment
    let namespace: Namespace.ID
    @Environment(\.onboardingIsWide) private var isWide
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width * 0.74, 340)
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(FirstEnvironment.allCases) { environment in
                        Button { select(environment) } label: {
                            FirstEnvironmentCard(environment: environment)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(pick == environment ? .isSelected : [])
                        .matchedGeometryEffect(id: environment, in: namespace)
                        .frame(width: width)
                        .scrollTransition { content, phase in
                            content.scaleEffect(reducesMotion || phase.isIdentity ? 1 : 0.94)
                        }
                    }
                }
                .scrollTargetLayout()
                .padding(.vertical, isWide ? 36 : 12)
            }
            .contentMargins(.horizontal, (proxy.size.width - width) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: position, anchor: .center)
            .scrollIndicators(.hidden)
            .scrollClipDisabled(!isWide)
            .mask { edges }
        }
        .sensoryFeedback(.selection, trigger: pick)
    }

    @ViewBuilder
    private var edges: some View {
        if isWide {
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 48)
                Color.black
            }
        } else {
            Color.black.padding(-100)
        }
    }

    private var position: Binding<String?> {
        Binding(
            get: { pick.id },
            set: { id in
                guard let environment = id.flatMap(FirstEnvironment.init) else { return }
                withAnimation(.smooth(duration: 0.35)) { pick = environment }
            }
        )
    }

    private func select(_ environment: FirstEnvironment) {
        withAnimation(.smooth(duration: 0.35)) { pick = environment }
    }
}

private struct FirstEnvironmentCard: View {
    let environment: FirstEnvironment
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        StageBanner(poster: environment.poster) {
            EnvironmentPosterArt(poster: environment.poster)
                .overlay(alignment: .topLeading) { text }
        }
        .contentShape(.rect(cornerRadius: StageCard.cornerRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(environment.title)
                .font(.app(.title2).bold())
            Text(environment.detail)
                .font(.app(.subheadline).weight(.medium))
                .opacity(0.85)
            if environment.isRecommended, !dynamicTypeSize.isAccessibilitySize {
                Text("Good first pick")
                    .font(.app(.footnote).weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(environment.poster.ink.opacity(0.14), in: .capsule)
                    .padding(.top, 5)
            }
        }
        .foregroundStyle(environment.poster.ink)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(20)
    }
}
