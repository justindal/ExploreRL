import SwiftUI

struct EvaluationTitle: View {
    let session: SavedSession
    var font = Font.app(.largeTitle).bold()
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.name)
                .font(font)
            Text(
                session.trainedDescription(
                    environmentTitle: environmentTitles[session.environmentID]
                        ?? session.environmentID)
            )
            .font(.app(.subheadline).weight(.medium))
            .monospacedDigit()
            .opacity(0.85)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
