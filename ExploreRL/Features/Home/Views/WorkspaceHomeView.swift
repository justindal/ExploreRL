import Gymnazo
import SwiftUI

struct WorkspaceHomeView: View {
    let envSpecs: [EnvSpec]
    let showsLearn: Bool
    @Bindable var vm: TrainViewModel
    let actions: HomeActions
    let openExplore: () -> Void
    @State private var home = HomeViewModel()
    @Environment(\.usesPosters) private var usesPosters
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?

    var body: some View {
        Group {
            if usesPosters {
                ModernWorkspaceHome(
                    story: story, showsLearn: showsLearn, actions: actions,
                    openExplore: openExplore)
            } else {
                SimplifiedWorkspaceHome(
                    story: story, showsLearn: showsLearn, actions: actions,
                    openExplore: openExplore)
            }
        }
        .background(AppColor.paper)
        .runBarInset()
        .exploreDestinations()
        .onAppear { home.loadSessions(specs: envSpecs) }
        .onChange(of: vm.savedRunCount) { home.loadSessions(specs: envSpecs) }
        .onChange(of: sync?.state.changeCount) { home.loadSessions(specs: envSpecs) }
        .onChange(of: envSpecs.map(\.id)) { home.loadSessions(specs: envSpecs) }
    }

    private var story: HomeStory {
        HomeStory(specs: envSpecs, runID: runID, home: home, vm: vm)
    }

    private var runID: String? {
        vm.currentRunID.flatMap { vm.trainingState(for: $0).status == .idle ? nil : $0 }
    }
}
