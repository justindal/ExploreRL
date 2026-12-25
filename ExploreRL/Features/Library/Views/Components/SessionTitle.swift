import SwiftUI

struct SessionTitle: View {
    let session: SavedSession
    var color = AppColor.ink
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.name)
                .font(.app(.title2).bold())
            Text("\(subject), \(session.savedDescription())")
                .font(.app(.subheadline).weight(.medium))
                .opacity(0.8)
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
    }

    private var subject: String {
        session.name.localizedStandardContains(environmentTitle)
            ? session.algorithmType.rawValue : environmentTitle
    }

    private var environmentTitle: String {
        environmentTitles[session.environmentID] ?? session.environmentID
    }
}
