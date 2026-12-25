import SwiftUI

struct SettingsLibraryCard: View {
    let viewModel: SettingsViewModel
    let perform: (SettingsAction) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.app(.title3).bold())
                    Text(detail)
                        .font(.app(.footnote).weight(.medium))
                        .opacity(0.8)
                }
                .foregroundStyle(Color(hex: 0x12384F))
                .frame(maxWidth: .infinity, alignment: .leading)
                if !dynamicTypeSize.isAccessibilitySize { fan }
            }
            HStack(spacing: 12) {
                button(viewModel.isExporting ? "Exporting…" : "Export all", action: .exportAgents)
                    .disabled(!viewModel.canExport)
                    .opacity(viewModel.canExport ? 1 : 0.5)
                button("Import", action: .importAgents)
            }
        }
        .padding(22)
        .background(Color(hex: 0xBFE3F2), in: .rect(cornerRadius: 26, style: .continuous))
    }

    private var title: String {
        switch viewModel.sessionCount {
        case 0: "No saved agents"
        case 1: "1 saved agent"
        default: "\(viewModel.sessionCount.formatted()) saved agents"
        }
    }

    private var detail: String {
        viewModel.hasSessions
            ? "On this \(DeviceKind.current.rawValue)" : "Save one after training, or import one"
    }

    private var posters: [EnvironmentPoster] {
        let saved = viewModel.savedPosters
        let fallback = [EnvironmentPoster.cartPole, .carRacing, .mountainCar]
        return Array((saved + fallback.filter { !saved.contains($0) }).prefix(3).reversed())
    }

    private var fan: some View {
        ZStack {
            ForEach(Array(posters.enumerated()), id: \.element) { index, poster in
                EnvironmentPosterArt(poster: poster)
                    .frame(width: 54, height: 70)
                    .clipShape(.rect(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(.white, lineWidth: 2)
                    }
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                    .rotationEffect(.degrees(Double(index - 1) * 11))
                    .offset(x: Double(index - 1) * 30, y: index == 1 ? -4 : 2)
            }
        }
        .frame(width: 124, height: 78)
        .accessibilityHidden(true)
    }

    private func button(_ title: String, action: SettingsAction) -> some View {
        Button { perform(action) } label: {
            Text(title)
                .font(.app(.subheadline).weight(.semibold))
                .foregroundStyle(Color(hex: 0x10182F))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(.white, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
    }
}
