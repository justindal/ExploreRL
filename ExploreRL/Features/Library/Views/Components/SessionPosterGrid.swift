import SwiftUI

struct SessionPosterGrid<Card: View>: View {
    let sessions: [SavedSession]
    @ViewBuilder let card: (SavedSession) -> Card
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(sessions) { card($0) }
            }
            .buttonStyle(.plain)
            .padding(AppLayout.sectionSpacing)
        }
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 420 : 280), spacing: 14)]
    }
}
