import SwiftUI

struct OnboardingText: View {
    let title: String
    let detail: String
    var isLarge = false
    @ScaledMetric(relativeTo: .largeTitle) private var wideTitleSize = 46.0
    @Environment(\.onboardingIsWide) private var isWide

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(titleFont)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.app(.body))
                .opacity(0.85)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var titleFont: Font {
        guard isLarge else { return .app(.title).bold() }
        return isWide ? .system(size: wideTitleSize, weight: .bold) : .app(.largeTitle).bold()
    }
}
