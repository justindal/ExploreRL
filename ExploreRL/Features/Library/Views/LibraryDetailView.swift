//
//  LibraryDetailView.swift
//  ExploreRL
//

import SwiftUI

struct LibraryDetailView: View {
    let session: SavedSession
    let onLoad: (SavedSession) -> Void
    let onEvaluate: (SavedSession) -> Void
    let onExport: (SavedSession) -> Void
    let onRename: (SavedSession) -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteAlert = false
    @Environment(\.usesPosters) private var usesPosters
    #if os(iOS)
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        content
            .navigationTitle(session.name)
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(isCompact ? .hidden : .automatic, for: .tabBar)
            #endif
            .toolbar {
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
                Text("This will permanently delete this saved session and its trained model.")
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
            ModernSessionDetail(session: session)
        } else {
            SimplifiedSessionDetail(session: session)
        }
    }

    private var wideContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SessionHero(session: session)
                primaryActions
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

    private var primaryActions: some View {
        SessionPrimaryActions(
            onLoad: { onLoad(session) },
            onEvaluate: { onEvaluate(session) }
        )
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
            Button("Rename Session", systemImage: "pencil") { onRename(session) }
            Button("Export Session", systemImage: "square.and.arrow.up") { onExport(session) }
            Button("Delete Session", systemImage: "trash", role: .destructive) {
                showDeleteAlert = true
            }
        }
        .tint(.primary)
    }

    @ViewBuilder
    private var metricsSection: some View {
        let state = session.trainingState
        if state.hasHistory {
            TrainingRewardPanel(state: state, algorithm: session.algorithmType, goal: nil)
                .padding(.vertical, 20)
                .surfacePanel(padding: 0)
        }

        SessionFacts(session: session)
            .surfacePanel()

        if state.hasHistory {
            TrainingChartsSection(state: state)
        }
    }
}
