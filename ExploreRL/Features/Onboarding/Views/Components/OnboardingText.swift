import SwiftUI

struct OnboardingText: View {
    let title: String
    let detail: String
    var isLarge = false
    var alignment = HorizontalAlignment.leading
    @ScaledMetric(relativeTo: .largeTitle) private var wideTitleSize = 46.0
    @Environment(\.onboardingIsWide) private var isWide

    var body: some View {
        VStack(alignment: alignment, spacing: 10) {
            Text(title)
                .font(titleFont)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)
            Text(detail)
                .font(.app(.body))
                .opacity(0.85)
        }
        .multilineTextAlignment(isCentered ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
    }

    private var isCentered: Bool { alignment == .center }

    private var titleFont: Font {
        guard isLarge else { return .app(.title).bold() }
        return isWide ? .system(size: wideTitleSize, weight: .bold) : .app(.largeTitle).bold()
    }
}
