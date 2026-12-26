import SwiftUI

struct SessionShowcase<Card: View, Header: View, Footer: View>: View {
    let sessions: [SavedSession]
    @ViewBuilder let card: (_ session: SavedSession, _ isFeatured: Bool) -> Card
    @ViewBuilder let header: Header
    @ViewBuilder let footer: Footer
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                header
                if let featured = sessions.first {
                    card(featured, true)
                }
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(sessions.dropFirst()) { card($0, false) }
                }
                footer
            }
            .buttonStyle(.plain)
            .padding(.horizontal, AppLayout.spacing)
            .padding(.bottom, AppLayout.spacing)
        }
    }

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 12),
            count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }
}
