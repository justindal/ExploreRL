//
//  LibraryDetailView.swift
//  ExploreRL
//

import SwiftUI

struct LibraryDetailView: View {
    let session: SavedSession
    let onLoad: (SavedSession) -> Void
    let onContinue: (SavedSession, _ step: Int) -> Void
    let onSaveCheckpoint: (RunCheckpoint, _ session: SavedSession, _ name: String) throws -> Void
    let onEvaluate: (SavedSession) -> Void
    let onExport: (SavedSession) -> Void
    let onRename: (SavedSession) -> Void
    let onCompare: (SavedSession) -> Void
    let onDelete: () -> Void
    var recentRunActions: RecentRunActions?

    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteAlert = false
    @State private var viewModel = SessionDetailViewModel()
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.environmentGoals) private var environmentGoals
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        content
            .onChange(of: session, initial: true) { viewModel.load(session) }
            .navigationTitle(session.name)
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(isCompact ? .hidden : .automatic, for: .tabBar)
            #endif
            .toolbar {
                if let recentRunActions {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Keep") { recentRunActions.keep(session) }
                            .tint(.primary)
                    }
                }
                ToolbarItem(placement: .primaryAction) { sessionMenu }
            }
            .confirmationDialog(
                "Delete Session?",
                isPresented: $showDeleteAlert,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(
                    deletesEverywhere
                        ? "This will permanently delete this saved session and its trained model from all your devices."
                        : "This will permanently delete this saved session and its trained model.")
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isCompact {
                    primaryActions
                        .environment(\.floatsCapsuleActions, true)
                        .padding(AppLayout.spacing)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if !isCompact {
            wideContent
        } else if usesPosters {
            ModernSessionDetail(
                session: session, state: state, issue: issue,
                chartsError: viewModel.chartsError, lacksReplayData: viewModel.lacksReplayData,
                canBeWatched: viewModel.canBeWatched, checkpoints: checkpoints)
        } else {
            SimplifiedSessionDetail(
                session: session, state: state, issue: issue,
                chartsError: viewModel.chartsError, lacksReplayData: viewModel.lacksReplayData,
                canBeWatched: viewModel.canBeWatched, checkpoints: checkpoints)
        }
    }

    private var wideContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SessionHero(session: session)
                primaryActions
                if let issue {
                    SessionNotice(message: issue.message)
                } else if viewModel.lacksReplayData {
                    SessionRefillNote()
                }
                if viewModel.canBeWatched { WatchAgentRow(session: session) }
                if let checkpoints { CheckpointsPanel(source: checkpoints) }
                RaceAgentRow(session: session)
                metricsSection
                SessionSettingsPanels(session: session)
            }
            .frame(maxWidth: AppLayout.contentMaxWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .labeledContentStyle(AdaptiveLabeledContentStyle())
        .background(AppColor.paper)
        .toolbar {
            #if os(iOS)
                ToolbarItem(placement: .principal) { Text(verbatim: "").accessibilityHidden(true) }
            #endif
        }
    }

    private var deletesEverywhere: Bool { sync?.isOn == true && session.origin != .autosaved }

    private var state: TrainingState {
        TrainingState(results: session.results, history: viewModel.history)
    }

    private var checkpoints: CheckpointSource? {
        guard !viewModel.checkpoints.isEmpty else { return nil }
        return CheckpointSource(
            environmentID: session.environmentID, state: state,
            goal: environmentGoals[session.environmentID], checkpoints: viewModel.checkpoints,
            continueTitle: "Continue from Here",
            canContinue: { _ in issue == nil },
            onContinue: { onContinue(session, $0.step) },
            onSave: { try onSaveCheckpoint($0, session, $1) })
    }

    private var issue: SessionCompatibilityIssue? { SessionCompatibility.issue(with: session) }

    private var primaryActions: some View {
        SessionPrimaryActions(
            onLoad: { onLoad(session) },
            onEvaluate: { onEvaluate(session) }
        )
        .disabled(issue != nil)
    }

    private var isCompact: Bool {
        #if os(iOS)
            horizontalSizeClass == .compact
        #else
            false
        #endif
    }

    private var sessionMenu: some View {
        Menu("More", systemImage: "ellipsis") {
            CompareButton { onCompare(session) }
            SavePresetButton(session: session)
            if let recentRunActions {
                RecentRunSaveButtons(run: session, actions: recentRunActions)
            } else {
                Button("Rename Session", systemImage: "pencil") { onRename(session) }
            }
            Button("Export Session", systemImage: "square.and.arrow.up") { onExport(session) }
            Button("Delete Session", systemImage: "trash", role: .destructive) {
                showDeleteAlert = true
            }
        }
        .tint(.primary)
    }

    @ViewBuilder
    private var metricsSection: some View {
        let state = state
        if state.hasHistory {
            TrainingRewardPanel(
                state: state, algorithm: session.algorithmType, goal: nil,
                checkpoints: viewModel.checkpoints)
                .padding(.vertical, 20)
                .surfacePanel(padding: 0)
        }

        if let error = viewModel.chartsError {
            SessionNotice(message: error)
        }

        SessionFacts(session: session, state: state)
            .surfacePanel()

        if state.hasHistory {
            TrainingChartsSection(state: state)
        }
    }
}
