import SwiftUI

struct WideEvaluation<RunBar: View>: View {
    let session: SavedSession
    let vm: EvaluateViewModel
    let width: Double
    let saving: EvaluationSaving?
    let onClose: () -> Void
    @ViewBuilder let runBar: RunBar
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 0) {
            stage
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ScrollView {
                EvaluationDetails(session: session, vm: vm, saving: saving, chartHeight: 170)
                    .padding(.vertical, 28)
            }
            .frame(width: min(400, max(320, width * 0.38)))
            .frame(maxHeight: .infinity)
            .background { AppColor.paper.ignoresSafeArea() }
        }
        #if os(iOS)
            .toolbarVisibility(.hidden, for: .navigationBar)
        #endif
    }

    private var stage: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                PlayCircleButton(title: "Close", symbol: "xmark", action: onClose)
                    .keyboardShortcut(.cancelAction)
                    .environment(\.playPalette, palette)
                EvaluationTitle(session: session, font: .app(.title).bold())
                    .foregroundStyle(palette.ink)
            }
            .padding(.horizontal, 24)
            picture
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
        .padding(.top, 24)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            runBar
                .environment(\.colorScheme, palette.colorScheme ?? colorScheme)
                .frame(maxWidth: 400)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
        }
        .background { backdrop.ignoresSafeArea() }
    }

    @ViewBuilder
    private var picture: some View {
        if showsEnvironment {
            GeometryReader { proxy in
                StageBanner(poster: poster) { EvaluationPicture(vm: vm, poster: poster) }
                    .environment(\.stageFillsWidth, false)
                    .environment(\.previewMaximumHeight, proxy.size.height)
                    .environment(\.previewMaximumScale, 2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else if usesPosters {
            Color.clear
        } else {
            EnvironmentPosterArt(poster: poster)
                .outlinedClip(in: .rect(cornerRadius: 30, style: .continuous))
        }
    }

    @ViewBuilder
    private var backdrop: some View {
        if usesPosters, !showsEnvironment {
            EnvironmentPosterArt(poster: poster)
        } else {
            palette.background
        }
    }

    private var showsEnvironment: Bool { vm.state.renderEnabled && vm.env != nil }

    private var palette: PlayPalette {
        PlayPalette(environmentID: session.environmentID, usesPosters: usesPosters)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: session.environmentID) }
}
