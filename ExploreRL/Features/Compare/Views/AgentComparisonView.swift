import SwiftUI

struct AgentComparisonView: View {
    @State private var viewModel: AgentComparisonViewModel
    @Environment(\.usesPosters) private var usesPosters
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    init(_ agents: AgentPair<SavedSession>, storage: SessionStorage = .shared) {
        _viewModel = State(initialValue: AgentComparisonViewModel(agents, storage: storage))
    }

    var body: some View {
        content
            .task { await viewModel.load() }
            .animation(.smooth, value: viewModel.curves)
            .labeledContentStyle(AdaptiveLabeledContentStyle())
            .navigationTitle("Compare")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("More", systemImage: "ellipsis") {
                        Section("Save settings as preset") {
                            ForEach(AgentSlot.allCases, id: \.self) { slot in
                                SavePresetButton(
                                    session: viewModel.agents[slot], title: viewModel.names[slot])
                            }
                        }
                    }
                    .menuIndicator(.hidden)
                    .tint(.primary)
                }
            }
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(isCompact ? .hidden : .automatic, for: .tabBar)
            #endif
    }

    @ViewBuilder
    private var content: some View {
        if !isCompact {
            WideComparison(viewModel: viewModel)
        } else if usesPosters {
            ModernComparison(viewModel: viewModel)
        } else {
            SimplifiedComparison(viewModel: viewModel)
        }
    }

    private var isCompact: Bool {
        #if os(iOS)
            horizontalSizeClass == .compact
        #else
            false
        #endif
    }
}
