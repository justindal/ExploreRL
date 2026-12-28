import Gymnazo
import SwiftUI

struct HomeSuggestionCard: View {
    let spec: EnvSpec
    let onTrain: () -> Void

    var body: some View {
        Button(action: onTrain) {
            EnvironmentPosterArt(poster: poster)
                .frame(minHeight: 190)
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(spec.title)
                            .font(.app(.title3).bold())
                        Text(spec.description ?? "")
                            .font(.app(.subheadline).weight(.medium))
                            .opacity(0.85)
                            .lineLimit(2)
                    }
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(poster.ink)
                    .padding(22)
                }
                .overlay(alignment: .bottomTrailing) {
                    Text("Train")
                        .font(.app(.subheadline).weight(.semibold))
                        .foregroundStyle(Color(hex: 0x10182F))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(.white, in: .capsule)
                        .padding(18)
                }
                .outlinedClip(in: .rect(cornerRadius: 30, style: .continuous))
                .contentShape(.rect(cornerRadius: 30, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: spec.id) }
}

struct HomeSuggestionRow: View {
    let spec: EnvSpec
    let onTrain: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            EnvironmentPosterArt(poster: EnvironmentPoster(environmentID: spec.id))
                .frame(width: 60, height: 60)
                .outlinedClip(in: .rect(cornerRadius: 15, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(spec.title)
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(spec.description ?? "")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onTrain) {
                Text("Train")
                    .font(.app(.subheadline).weight(.semibold))
                    .foregroundStyle(AppColor.paper)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(AppColor.brand, in: .capsule)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Train \(spec.title)")
        }
    }
}
