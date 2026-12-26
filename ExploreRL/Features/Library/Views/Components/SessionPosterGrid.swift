import SwiftUI

struct SessionPosterGrid<Card: View, Header: View, Footer: View>: View {
    let sessions: [SavedSession]
    @ViewBuilder let card: (SavedSession) -> Card
    @ViewBuilder let header: Header
    @ViewBuilder let footer: Footer
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(spacing: AppLayout.sectionSpacing) {
                header
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(sessions) { card($0) }
                }
                footer
            }
            .buttonStyle(.plain)
            .padding(AppLayout.sectionSpacing)
        }
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 420 : 280), spacing: 14)]
    }
}
