import SwiftUI

struct TrainingStagePlaceholder: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let isWide: Bool
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.environmentTitles) private var environmentTitles

    var body: some View {
        if isWide {
            workspace
        } else {
            StagePage(poster: poster, pinsHeader: true, fillsBackground: false) {
                StageHeader(poster: poster, isFolded: !isRendering) {
                    StagePosterPicture(poster: poster)
                } details: {
                    title(color: poster.ink)
                }
            } sheet: {
                Color.clear.frame(height: 600)
            } title: { _ in
                EmptyView()
            }
            .scrollDisabled(true)
        }
    }

    private var workspace: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                title(color: usesPosters ? poster.ink : AppColor.ink)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background {
                        (usesPosters ? poster.background : AppColor.paper).ignoresSafeArea()
                    }
                AppColor.paper
                    .ignoresSafeArea()
                    .frame(
                        width: TrainingWorkspaceView<TrainingRunMenu>.sidePanelWidth(
                            in: proxy.size.width))
            }
        }
    }

    private func title(color: Color) -> some View {
        TrainingStageTitle(
            id: id, vm: vm, color: color, signal: .clear,
            title: environmentTitles[id],
            activity: session == nil ? "Getting ready" : "Opening your agent")
    }

    private var isRendering: Bool {
        (session?.trainingConfig ?? vm.trainingConfig(for: id)).renderDuringTraining
    }

    private var session: SavedSession? { vm.openingSessions[id] }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: id) }
}
