import SwiftUI

struct LibraryView: View {
    @Binding var externalImportURLs: [URL]
    let savedRunCount: Int
    var onLoad: (SavedSession) -> Void
    let onContinue: (SavedSession, _ step: Int) -> Void
    var onEvaluate: (SavedSession) -> Void

    @Environment(\.environmentTitles) private var environmentTitles
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.openPlay) private var openPlay
    @Environment(\.openWatch) private var openWatch
    @Environment(\.trainWithPreset) private var trainWithPreset
    @Environment(PresetsViewModel.self) private var presets
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?
    @State private var viewModel = LibraryViewModel()
    @State private var showImportPicker = false
    @State private var searchText = ""
    @State private var shareURL: URL?
    @State private var deleteRequest: DeleteRequest?
    @State private var recentRunRequest: RecentRunRequest?
    @State private var path: [LibraryRoute] = []
    @State private var agentToCompare: SavedSession?
    @State private var sessionToRename: SavedSession?
    @State private var renameText = ""
    @State private var showsFilters = false

    private var groupedSessions: [(envID: String, sessions: [SavedSession])] {
        viewModel.groupedSessions(matching: searchText)
    }

    private var sessions: [SavedSession] {
        viewModel.sortedAndFilteredSessions(matching: searchText)
    }

    private var recentRuns: [SavedSession] {
        viewModel.filteredRecentRuns(matching: searchText)
    }

    private var unreadableSessions: [UnreadableSession] {
        let isNarrowed =
            !viewModel.algorithmFilters.isEmpty
            || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return isNarrowed ? [] : viewModel.unreadableSessions
    }

    private var noResultsDescription: String {
        let hasSearch = !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasFilters = !viewModel.algorithmFilters.isEmpty
        switch (hasSearch, hasFilters) {
        case (true, true):
            return
                "No sessions match '\(searchText)' with the current filters. Try adjusting your search or filters."
        case (true, false):
            return "No sessions match '\(searchText)'. Try a different search term."
        case (false, true):
            return "No sessions match the selected filters. Try adjusting your filters."
        case (false, false):
            return "No sessions found."
        }
    }

    private var hasDeleteError: Binding<Bool> {
        Binding(
            get: { viewModel.deleteError != nil },
            set: { if !$0 { viewModel.deleteError = nil } }
        )
    }

    private var hasTransferError: Binding<Bool> {
        Binding(
            get: { viewModel.transferError != nil },
            set: { if !$0 { viewModel.transferError = nil } }
        )
    }

    private var hasRenameError: Binding<Bool> {
        Binding(
            get: { viewModel.renameError != nil },
            set: { if !$0 { viewModel.renameError = nil } }
        )
    }

    private var hasExportError: Binding<Bool> {
        Binding(
            get: { viewModel.exportError != nil },
            set: { if !$0 { viewModel.exportError = nil } }
        )
    }

    private var hasImportResult: Binding<Bool> {
        Binding(
            get: { viewModel.lastImportedCount != nil },
            set: { if !$0 { viewModel.lastImportedCount = nil } }
        )
    }

    var body: some View {
        libraryStack
            .alert("Delete Failed", isPresented: hasDeleteError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.deleteError ?? "")
            }
            .alert("Rename Failed", isPresented: hasRenameError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.renameError ?? "")
            }
            .alert("Transfer Failed", isPresented: hasTransferError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.transferError ?? "")
            }
            .alert("Import Complete", isPresented: hasImportResult) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Imported \(viewModel.lastImportedCount ?? 0) session(s).")
            }
            .alert("Export Failed", isPresented: hasExportError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.exportError ?? "")
            }
            .alert(
                "Delete Session?",
                isPresented: Binding(
                    get: { deleteRequest != nil },
                    set: { if !$0 { deleteRequest = nil } }
                ),
                presenting: deleteRequest
            ) { request in
                Button("Delete", role: .destructive) {
                    confirmDelete(request)
                }
                Button("Cancel", role: .cancel) {
                    deleteRequest = nil
                }
            } message: { request in
                Text(
                    "Are you sure you want to delete '\(request.name)'? This will permanently delete this saved session and its trained model\(deletesEverywhere(request) ? " from all your devices" : "")."
                )
            }
            .modify { view in
                #if os(iOS)
                    view.sheet(
                        isPresented: Binding(
                            get: { shareURL != nil },
                            set: { if !$0 { shareURL = nil } }
                        )
                    ) {
                        if let shareURL {
                            SessionShareSheet(url: shareURL)
                                .presentationDetents([.medium])
                        }
                    }
                #else
                    view
                #endif
            }
            .fileImporter(
                isPresented: $showImportPicker,
                allowedContentTypes: [SessionStorage.archiveContentType],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    viewModel.importSessions(from: urls)
                case .failure(let error):
                    viewModel.transferError = error.localizedDescription
                }
            }
            .searchable(
                text: $searchText,
                prompt: "Search agents"
            )
            .alert(
                "Rename Session",
                isPresented: Binding(
                    get: { sessionToRename != nil },
                    set: {
                        if !$0 {
                            sessionToRename = nil
                            renameText = ""
                        }
                    }
                ),
                presenting: sessionToRename
            ) { session in
                TextField("Session name", text: $renameText)
                Button("Save") {
                    commitRename()
                }
                Button("Cancel", role: .cancel) {
                    sessionToRename = nil
                    renameText = ""
                }
            } message: { session in
                Text("Enter a new name for '\(session.name)'.")
            }
    }

    private var libraryStack: some View {
        NavigationStack(path: $path) {
            sidebarContent
                .runBarInset()
        }
        .onAppear {
            viewModel.loadSessions()
            consumePendingImports()
        }
        .onChange(of: savedRunCount) { viewModel.loadSessions() }
        .onChange(of: sync?.state.changeCount) { viewModel.loadSessions() }
        .environment(\.agentsNotUploaded, sync?.state.notUploaded ?? [])
        .recentRunPrompts($recentRunRequest, viewModel: viewModel) { agent, run in
            path = path.map { $0 == .agent(run.id) ? .agent(agent.id) : $0 }
        }
        .sheet(item: $agentToCompare) { agent in
            ComparisonPicker(agent: agent, candidates: viewModel.comparisonCandidates(for: agent)) {
                path.append(.comparison(agent.id, $0.id))
            }
        }
        .onChange(of: externalImportURLs) { _, _ in
            consumePendingImports()
        }
        .onChange(of: presets.presetToShow, initial: true) { _, id in
            guard let id else { return }
            presets.presetToShow = nil
            path = [.presets, .preset(id)]
        }
    }

    @ViewBuilder
    private var sidebarContent: some View {
        Group {
            if viewModel.sessions.isEmpty && viewModel.recentRuns.isEmpty
                && viewModel.unreadableSessions.isEmpty
            {
                ContentUnavailableView {
                    Label("No Saved Sessions", systemImage: "tray")
                } description: {
                    Text(
                        isDownloading
                            ? "Checking iCloud for your agents…"
                            : "Train an agent and save your progress to see it here.")
                } actions: {
                    syncPanel
                        .frame(maxWidth: 480)
                        .multilineTextAlignment(.leading)
                }
            } else if groupedSessions.isEmpty && recentRuns.isEmpty && unreadableSessions.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text(noResultsDescription)
                )
            } else if usesPosters && horizontalSizeClass == .regular {
                SessionPosterGrid(sessions: groupedSessions.flatMap(\.sessions)) { session in
                    NavigationLink(value: LibraryRoute.agent(session.id)) {
                        SessionPosterCard(session: session)
                    }
                    .contextMenu { sessionActions(session) }
                } header: {
                    syncPanel
                    RecentRunPanel(runs: recentRuns, actions: recentRunActions)
                } footer: {
                    unreadablePanel
                }
            } else if usesPosters {
                SessionShowcase(sessions: sessions) { session, isFeatured in
                    NavigationLink(value: LibraryRoute.agent(session.id)) {
                        SessionShowcaseCard(session: session, isFeatured: isFeatured)
                    }
                    .contextMenu { sessionActions(session) }
                } header: {
                    syncPanel
                    RecentRunPanel(runs: recentRuns, actions: recentRunActions)
                } footer: {
                    unreadablePanel
                }
                .refreshable { await refresh() }
            } else {
                List {
                    if LibrarySyncPanel.isNeeded(for: sync) {
                        Section { syncPanel.paperListRow() }
                            #if os(iOS)
                                .listSectionSpacing(
                                    horizontalSizeClass == .compact && recentRuns.isEmpty
                                        ? .custom(4) : .default)
                            #endif
                    }
                    if !recentRuns.isEmpty {
                        Section(RecentRunList.title) {
                            RecentRunList(runs: recentRuns, actions: recentRunActions)
                        }
                    }
                    if horizontalSizeClass == .compact {
                        if !sessions.isEmpty {
                            Section {
                                sessionRows(sessions)
                            } header: {
                                if !recentRuns.isEmpty { Text("Saved agents") }
                            }
                        }
                    } else {
                        ForEach(groupedSessions, id: \.envID) { group in
                            Section(environmentTitles[group.envID] ?? group.envID) {
                                sessionRows(group.sessions)
                            }
                        }
                    }
                    if !unreadableSessions.isEmpty {
                        Section("Can't be opened") { unreadableRows }
                    }
                }
                .listStyle(libraryListStyle)
                .paperList()
                .refreshable { await refresh() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColor.paper)
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showImportPicker = true
                } label: {
                    Label("Import", systemImage: "square.and.arrow.down")
                }
            }

            ToolbarItem(placement: .automatic) {
                NavigationLink(value: LibraryRoute.presets) {
                    Label("Presets", systemImage: "slider.horizontal.3")
                }
            }

            ToolbarItem(placement: .automatic) {
                Button("Sort and Filter", systemImage: filterSymbol) { showsFilters = true }
                    .popover(isPresented: $showsFilters) {
                        LibraryFilters(
                            viewModel: viewModel, matchCount: sessions.count + recentRuns.count)
                    }
            }
        }
        .navigationDestination(for: LibraryRoute.self) { destination(for: $0) }
    }

    private var filterSymbol: String {
        viewModel.algorithmFilters.isEmpty
            ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill"
    }

    @ViewBuilder
    private var syncPanel: some View {
        if let sync { LibrarySyncPanel(sync: sync) }
    }

    private var isDownloading: Bool { sync?.isOn == true && sync?.state.status == .working }

    private func refresh() async {
        await sync?.refresh()
        viewModel.loadSessions()
    }

    private func deletesEverywhere(_ request: DeleteRequest) -> Bool {
        guard sync?.isOn == true else { return false }
        if case .saved(let session) = request { return session.origin != .autosaved }
        return true
    }

    @ViewBuilder
    private func destination(for route: LibraryRoute) -> some View {
        switch route {
        case .agent(let id):
            if let session = viewModel.agent(withID: id) {
                LibraryDetailView(
                    session: session,
                    onLoad: onLoad,
                    onContinue: onContinue,
                    onSaveCheckpoint: viewModel.saveCheckpoint,
                    onEvaluate: onEvaluate,
                    onExport: exportAndShare,
                    onRename: beginRenaming,
                    onCompare: { agentToCompare = $0 },
                    onDelete: { viewModel.delete(session: session) },
                    recentRunActions: session.origin == .autosaved ? recentRunActions : nil
                )
                .runBarInset()
            } else {
                sessionNotFound
            }
        case .presets:
            PresetLibraryView()
                .runBarInset()
        case .preset(let id):
            PresetDetailView(id: id, environmentID: nil, onUse: trainWithPreset.perform)
                .runBarInset()
        case .comparison(let first, let second):
            if let first = viewModel.agent(withID: first),
                let second = viewModel.agent(withID: second)
            {
                AgentComparisonView(AgentPair(first, second))
                    .runBarInset()
            } else {
                sessionNotFound
            }
        }
    }

    private var sessionNotFound: some View {
        ContentUnavailableView(
            "Session Not Found",
            systemImage: "exclamationmark.triangle"
        )
    }

    private var recentRunActions: RecentRunActions {
        RecentRunActions(
            load: onLoad, evaluate: onEvaluate,
            keep: { recentRunRequest = .keep($0) },
            update: { recentRunRequest = .update($1, from: $0) },
            compare: { agentToCompare = $0 }, delete: requestDelete, parent: viewModel.parent)
    }

    private var unreadablePanel: some View {
        UnreadableSessionPanel(
            sessions: unreadableSessions,
            onShare: exportAndShare,
            onDelete: { deleteRequest = .unreadable($0) })
    }

    private var unreadableRows: some View {
        ForEach(unreadableSessions) { session in
            UnreadableSessionRow(
                session: session,
                onShare: { exportAndShare(session) },
                onDelete: { deleteRequest = .unreadable(session) }
            )
            .padding(.vertical, 6)
            .paperListRow()
        }
    }

    private func sessionRows(_ sessions: [SavedSession]) -> some View {
        ForEach(sessions) { session in
            NavigationLink(value: LibraryRoute.agent(session.id)) {
                SavedSessionRow(session: session)
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .paperListRow()
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Delete", systemImage: "trash", role: .destructive) {
                    requestDelete(session)
                }
            }
            .contextMenu { sessionActions(session) }
        }
    }

    @ViewBuilder
    private func sessionActions(_ session: SavedSession) -> some View {
        Group {
            Button {
                onLoad(session)
            } label: {
                Label(
                    "Keep Training",
                    systemImage: "play.fill"
                )
            }
            Button {
                onEvaluate(session)
            } label: {
                Label(
                    "Evaluate",
                    systemImage: "checkmark.circle"
                )
            }
        }
        .disabled(SessionCompatibility.issue(with: session) != nil)
        WatchAgentMenuButton(session: session, openWatch: openWatch)
        RaceAgentMenuButton(session: session, openPlay: openPlay)
        CompareButton { agentToCompare = session }
        SavePresetButton(session: session)
        Button {
            beginRenaming(session)
        } label: {
            Label(
                "Rename",
                systemImage: "pencil"
            )
        }
        Button {
            exportAndShare(session)
        } label: {
            Label(
                "Export",
                systemImage: "square.and.arrow.up"
            )
        }
        Divider()
        Button(role: .destructive) {
            requestDelete(session)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    private var libraryListStyle: some ListStyle {
        #if os(macOS)
            return InsetListStyle()
        #else
            return InsetGroupedListStyle()
        #endif
    }

    private func exportAndShare(_ session: SavedSession) {
        share { try viewModel.exportSession(session) }
    }

    private func exportAndShare(_ session: UnreadableSession) {
        share { try viewModel.exportSession(session) }
    }

    private func share(_ export: () throws -> URL) {
        do {
            let exportURL = try export()
            #if os(macOS)
                SessionSharePresenter.present(url: exportURL)
            #else
                shareURL = nil
                shareURL = exportURL
            #endif
        } catch {
            #if !os(macOS)
                shareURL = nil
            #endif
            viewModel.exportError = error.localizedDescription
        }
    }

    private func beginRenaming(_ session: SavedSession) {
        sessionToRename = session
        renameText = session.name
    }

    private func requestDelete(_ session: SavedSession) {
        deleteRequest = .saved(session)
    }

    private func confirmDelete(_ request: DeleteRequest) {
        deleteRequest = nil
        switch request {
        case .saved(let session): viewModel.delete(session: session)
        case .unreadable(let session): viewModel.delete(session)
        }
    }

    private func commitRename() {
        guard let session = sessionToRename else { return }
        viewModel.rename(sessionID: session.id, to: renameText)
        sessionToRename = nil
        renameText = ""
    }

    private func consumePendingImports() {
        guard !externalImportURLs.isEmpty else { return }
        let urls = externalImportURLs
        externalImportURLs.removeAll()
        viewModel.importSessions(from: urls)
    }
}

private enum DeleteRequest {
    case saved(SavedSession)
    case unreadable(UnreadableSession)

    var name: String {
        switch self {
        case .saved(let session): session.name
        case .unreadable(let session): session.name
        }
    }
}
