import SwiftUI

struct ExploreDocPage<Content: View>: View {
    let title: String
    let relatedItems: [ExploreItem]
    @ViewBuilder let content: Content

    init(title: String, relatedItems: [ExploreItem] = [], @ViewBuilder content: () -> Content) {
        self.title = title
        self.relatedItems = relatedItems
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                content

                if !relatedItems.isEmpty {
                    relatedTopicsSection
                }
            }
            .frame(maxWidth: AppLayout.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .background(AppColor.paper)
    }

    private var relatedTopicsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
                .padding(.top, 8)

            Text("Related Topics")
                .font(.app(.headline))

            ForEach(relatedItems) { item in
                NavigationLink(value: item) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.app(.subheadline).weight(.medium))
                                .foregroundStyle(.primary)
                            Text(item.subtitle)
                                .font(.app(.caption))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.app(.caption))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(10)
                    .background(AppColor.surface, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
