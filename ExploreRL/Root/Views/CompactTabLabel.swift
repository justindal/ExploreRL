import SwiftUI

struct CompactTabLabel: View {
    let tab: AppTab
    let systemImage: String
    let showsTitle: Bool

    var body: some View {
        Label {
            Text(showsTitle ? tab.rawValue : "")
        } icon: {
            Image(systemName: systemImage)
        }
        .accessibilityLabel(tab.rawValue)
    }
}
