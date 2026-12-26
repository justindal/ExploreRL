import SwiftUI

struct HomeCollectionCard: View {
    let collection: HomeCollection
    let onOpen: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(collection.trainedCount, format: .number)
                    .font(.app(.largeTitle).bold())
                    .foregroundStyle(AppColor.ink)
                Text("of \(collection.entries.count) trained")
                    .font(.app(.subheadline).weight(.medium))
                    .foregroundStyle(AppColor.secondaryInk)
                Spacer(minLength: 8)
                if collection.solvedCount > 0 {
                    Label("\(collection.solvedCount) solved", systemImage: "checkmark.seal.fill")
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(AppColor.improving)
                }
            }
            .monospacedDigit()
            .accessibilityElement(children: .combine)
            HomeCollectionGrid(collection: collection, onOpen: onOpen)
        }
        .surfacePanel(padding: 18)
    }
}

struct HomeCollectionGrid: View {
    let collection: HomeCollection
    let onOpen: (String) -> Void

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 46, maximum: 72), spacing: 8)],
            alignment: .leading, spacing: 8
        ) {
            ForEach(collection.entries) { entry in
                Button { onOpen(entry.id) } label: { HomeCollectionTile(entry: entry) }
                    .buttonStyle(.plain)
                    .homeRunSource(.environment(entry.id), cornerRadius: 13)
                    .help(entry.title)
            }
        }
    }
}
