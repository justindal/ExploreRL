import SwiftUI

struct FAQSheet: View {
    let viewModel: SettingsViewModel
    @State private var openItem: FAQItem.ID?

    var body: some View {
        SheetPage("Questions and answers") {
            ForEach(FAQTopic.allCases) { topic in
                RunSettingsGroup(title: topic.title) {
                    ForEach(topic.items) { item in
                        FAQRow(item: item, isOpen: openItem == item.id, viewModel: viewModel) {
                            openItem = openItem == item.id ? nil : item.id
                        }
                    }
                }
            }
        }
        .animation(.snappy(duration: 0.25), value: openItem)
    }
}
