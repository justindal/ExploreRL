import SwiftUI

struct HomeCollectionTile: View {
    let entry: HomeCollection.Entry

    var body: some View {
        EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: entry.id))
            .aspectRatio(1, contentMode: .fit)
            .saturation(isTrained ? 1 : 0)
            .opacity(isTrained ? 1 : 0.28)
            .outlinedClip(in: shape)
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
            .contentShape(shape)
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

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 13, style: .continuous) }
}
