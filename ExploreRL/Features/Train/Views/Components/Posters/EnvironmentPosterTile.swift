import SwiftUI

struct EnvironmentPosterTile: View {
    let environmentID: String
    let title: String
    let detail: String
    var isSolved = false

    var body: some View {
        EnvironmentPosterArt(poster: poster)
            .frame(minHeight: 196)
            .overlay(alignment: .topLeading) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.app(.headline))
                            .lineLimit(2)
                        Text(detail)
                            .font(.app(.footnote).weight(.medium))
                            .opacity(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if isSolved { SolvedMark().font(.app(.title3)) }
                }
                .foregroundStyle(poster.ink)
                .multilineTextAlignment(.leading)
                .padding(16)
            }
            .clipShape(.rect(cornerRadius: 26, style: .continuous))
            .contentShape(.rect(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var poster: EnvironmentPoster {
        EnvironmentPoster(environmentID: environmentID)
    }
}
