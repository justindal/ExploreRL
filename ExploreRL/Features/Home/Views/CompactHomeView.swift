import Gymnazo
import SwiftUI

struct CompactHomeView: View {
    let envSpecs: [EnvSpec]
    let showsLearn: Bool
    @Bindable var vm: TrainViewModel
    let actions: HomeActions
    @State private var home = HomeViewModel()
    @Environment(\.usesPosters) private var usesPosters
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?

    var body: some View {
        Group {
            if usesPosters {
                ModernHomeView(
                    envSpecs: envSpecs, showsLearn: showsLearn, runID: runID, vm: vm, home: home,
                    actions: actions)
            } else {
                SimplifiedHomeView(
                    envSpecs: envSpecs, showsLearn: showsLearn, runID: runID, vm: vm, home: home,
                    actions: actions)
            }
        }
        .background(AppColor.paper)
        .runBarInset()
        .onAppear { home.loadSessions(specs: envSpecs) }
        .onChange(of: vm.savedRunCount) { home.loadSessions(specs: envSpecs) }
        .onChange(of: sync?.state.changeCount) { home.loadSessions(specs: envSpecs) }
        .onChange(of: envSpecs.map(\.id)) { home.loadSessions(specs: envSpecs) }
    }

    private var runID: String? {
        vm.currentRunID.flatMap { vm.trainingState(for: $0).status == .idle ? nil : $0 }
    }
}
