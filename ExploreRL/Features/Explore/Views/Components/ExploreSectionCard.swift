import SwiftUI

struct ExploreSectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.app(.headline))

            content
        }
        .surfacePanel()
    }
}
