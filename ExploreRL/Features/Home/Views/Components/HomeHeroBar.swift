import SwiftUI

struct HomeHeroBar<Control: View>: View {
    let title: String
    let detail: String
    let action: () -> Void
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 12) {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.app(.headline))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.app(.footnote))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            control
        }
        .padding(.leading, 22)
        .padding(.trailing, 11)
        .padding(.vertical, 11)
        .trainingBarSurface()
    }
}

struct HomeHeroPlayButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: "play.fill", action: action)
            .labelStyle(.iconOnly)
            .font(.app(.body).weight(.semibold))
            .foregroundStyle(.primary)
            .frame(width: 44, height: 44)
            .background(.primary.opacity(0.14), in: .circle)
            .contentShape(Circle())
            .buttonStyle(.plain)
    }
}
