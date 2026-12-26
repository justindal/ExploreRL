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
                Label("\(collection.solvedCount) solved", systemImage: "checkmark.seal.fill")
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.improving)
            }
            .monospacedDigit()
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8
            ) {
                ForEach(collection.entries) { entry in
                    Button { onOpen(entry.id) } label: { HomeCollectionTile(entry: entry) }
                        .buttonStyle(.plain)
                }
            }
        }
        .surfacePanel(padding: 18)
    }
}

private struct HomeCollectionTile: View {
    let entry: HomeCollection.Entry

    var body: some View {
        EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: entry.id))
            .aspectRatio(1, contentMode: .fit)
            .saturation(isTrained ? 1 : 0)
            .opacity(isTrained ? 1 : 0.28)
            .clipShape(.rect(cornerRadius: 13, style: .continuous))
            .overlay(alignment: .bottomTrailing) {
                if entry.progress == .solved {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(Color(hex: 0x10182F))
                        .frame(width: 18, height: 18)
                        .background(.white, in: .circle)
                        .padding(4)
                }
            }
            .contentShape(.rect(cornerRadius: 13, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(entry.title)
            .accessibilityValue(value)
    }

    private var isTrained: Bool { entry.progress != .untrained }

    private var value: String {
        switch entry.progress {
        case .untrained: "Not trained yet"
        case .trained: "Trained"
        case .solved: "Solved"
        }
    }
}
