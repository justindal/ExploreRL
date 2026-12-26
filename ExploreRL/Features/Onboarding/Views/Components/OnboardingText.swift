import SwiftUI

struct OnboardingText: View {
    let title: String
    let detail: String
    var isLarge = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(isLarge ? .system(.largeTitle, weight: .bold) : .app(.title).bold())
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
}
