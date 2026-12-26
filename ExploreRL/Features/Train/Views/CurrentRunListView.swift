import Gymnazo
import SwiftUI

struct CurrentRunListView: View {
    let run: EnvSpec
    let specs: [EnvSpec]
    @Bindable var vm: TrainViewModel
    @Binding var searchText: String
    let openRun: (String) -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        ScrollViewReader { scroll in
            StagePage(poster: poster, progress: progress, pinsHeader: true) {
                CurrentRunHeader(id: run.id, title: run.title, vm: vm) { openRun(run.id) }
            } sheet: {
                VStack(alignment: .leading, spacing: 14) {
                    Text("All environments")
                        .font(.app(.title3).bold())
                        .foregroundStyle(AppColor.ink)
                        .padding(.leading, 8)
                        .id(Self.listTitleID)
                    if horizontalSizeClass == .compact {
                        EnvironmentSearchField(text: $searchText) {
                            withAnimation(.smooth) { scroll.scrollTo(Self.listTitleID, anchor: .top) }
                        }
                    }
                    if specs.isEmpty, !searchText.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    }
                    EnvironmentPosterGrid(specs: specs, vm: vm)
                }
                .padding(.horizontal, horizontalSizeClass == .compact ? AppLayout.spacing : 24)
            } title: { state in
                StageNavigationText(poster: poster, title: "Train", scroll: state)
            }
        }
        #if os(iOS)
            .scrollDismissesKeyboard(.interactively)
        #else
            .toolbar(removing: .title)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #endif
    }

    private static let listTitleID = "allEnvironments"

    private var progress: Double {
        vm.trainingState(for: run.id)
            .progress(totalTimesteps: vm.trainingConfig(for: run.id).totalTimesteps)
    }

    private var poster: EnvironmentPoster { EnvironmentPoster(environmentID: run.id) }
}
