import SwiftUI

struct SessionSettingsPanels: View {
    let session: SavedSession
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        panel("Hyperparameters", session.hyperparameters)
        if !session.environmentFacts.isEmpty {
            panel("Environment", session.environmentFacts)
        }
    }

    private func panel(_ title: String, _ facts: [SessionFact]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.app(.headline))
            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(facts) { LabeledContent($0.title, value: $0.value) }
            }
            .font(.app(.subheadline))
        }
        .surfacePanel()
    }

    private var columns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 240))]
    }
}
