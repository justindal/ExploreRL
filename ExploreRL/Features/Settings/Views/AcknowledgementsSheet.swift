import SwiftUI

struct AcknowledgementsSheet: View {
    var body: some View {
        SheetPage("Acknowledgements", detail: "ExploreRL stands on the work of these projects.") {
            group("Built with", Acknowledgement.packages)
            group("Learned from", Acknowledgement.references)
        }
    }

    private func group(_ title: String, _ items: [Acknowledgement]) -> some View {
        RunSettingsGroup(title: title) {
            ForEach(items) { AcknowledgementRow(item: $0) }
        }
    }
}
