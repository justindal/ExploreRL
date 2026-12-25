//
//  EvaluateView.swift
//  ExploreRL
//

import SwiftUI

struct EvaluateView: View {
    @Binding var sessionToLoad: SavedSession?
    var onGoToLibrary: (() -> Void)?
    var usesWorkspaceNavigation: Bool
    @Environment(\.usesPosters) private var usesPosters
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var viewModel = EvaluateViewModel()
    @State private var selectedSession: SavedSession?
    @State private var searchText = ""

    init(
        sessionToLoad: Binding<SavedSession?> = .constant(nil),
        onGoToLibrary: (() -> Void)? = nil,
        usesWorkspaceNavigation: Bool = false
    )
    {
        _sessionToLoad = sessionToLoad
        self.onGoToLibrary = onGoToLibrary
        self.usesWorkspaceNavigation = usesWorkspaceNavigation
        _selectedSession = State(
            initialValue: usesWorkspaceNavigation ? sessionToLoad.wrappedValue : nil
        )
    }

    var body: some View {
        Group {
            if usesWorkspaceNavigation {
                workspaceLayout
            } else {
                sheetLayout
            }
        }
        .onAppear {
            viewModel.loadSessions()
        }
        .onChange(of: sessionToLoad, initial: true) { _, newValue in
            guard let session = newValue else { return }
            sessionToLoad = nil
            viewModel.loadSessions()
            selectSession(session)
        }
        .onDisappear {
            if usesWorkspaceNavigation {
                viewModel.stopEvaluation()
            }
        }
    }

    private var workspaceLayout: some View {
        NavigationStack {
            if let selectedSession {
                EvaluateDetailView(
                    session: selectedSession, vm: viewModel, showsCloseButton: false
                )
                .id(selectedSession.id)
                .runBarInset()
                .toolbar {
                    ToolbarItem(placement: .navigation) {
                        Button("Agents", systemImage: "chevron.backward") {
                            viewModel.stopEvaluation()
                            self.selectedSession = nil
                        }
                        .tint(.primary)
                    }
                }
            } else {
                browser
                    .runBarInset()
            }
        }
    }

    private var sheetLayout: some View {
        NavigationStack {
            browser
                .runBarInset()
        }
        .sheet(item: $selectedSession) { session in
            NavigationStack {
                EvaluateDetailView(session: session, vm: viewModel)
            }
        }
    }

    private var browser: some View {
        browserContent
            .navigationTitle("Evaluate")
            .searchable(text: $searchText, prompt: "Search agents")
    }

    private var browserContent: some View {
        browserResults
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.paper)
    }

    @ViewBuilder
    private var browserResults: some View {
        if viewModel.sessions.isEmpty {
            ContentUnavailableView {
                Label("No Agents to Evaluate", systemImage: "play.square.stack")
            } description: {
                Text("Agents appear here after you train and save them in the Library.")
            } actions: {
                if let onGoToLibrary {
                    Button("Go to Library") {
                        onGoToLibrary()
                    }
                    .buttonStyle(.capsuleAction)
                    .fixedSize()
                }
            }
        } else if filteredSessions.isEmpty {
            ContentUnavailableView.search(text: searchText)
        } else if usesPosters && horizontalSizeClass == .regular {
            SessionPosterGrid(sessions: filteredSessions) { session in
                Button {
                    selectSession(session)
                } label: {
                    SessionPosterCard(session: session)
                }
                .accessibilityHint("Opens evaluation settings")
            }
        } else if usesPosters {
            SessionShowcase(sessions: filteredSessions) { session, isFeatured in
                Button {
                    selectSession(session)
                } label: {
                    SessionShowcaseCard(
                        session: session, isFeatured: isFeatured, showsPlayBadge: true)
                }
                .accessibilityHint("Opens evaluation settings")
            }
        } else {
            sessionList
        }
    }

    private var sessionList: some View {
        List {
            if horizontalSizeClass == .compact {
                sessionRows(filteredSessions)
            } else {
                ForEach(groupedSessions, id: \.algorithm) { group in
                    Section(group.algorithm) { sessionRows(group.sessions) }
                }
            }
        }
        .listStyle(evaluateListStyle)
        .paperList()
    }

    private func sessionRows(_ sessions: [SavedSession]) -> some View {
        ForEach(sessions) { session in
            EvaluateSessionRow(session: session) { selectSession(session) }
                .paperListRow()
        }
    }

    private func selectSession(_ session: SavedSession) {
        selectedSession = session
    }

    private var groupedSessions: [(algorithm: String, sessions: [SavedSession])] {
        let grouped = Dictionary(grouping: filteredSessions, by: \.algorithmType.rawValue)
        return grouped.keys.sorted().map { key in
            (algorithm: key, sessions: grouped[key] ?? [])
        }
    }

    private var filteredSessions: [SavedSession] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.sessions }

        return viewModel.sessions.filter { session in
            session.name.localizedStandardContains(query)
                || session.environmentID.localizedStandardContains(query)
                || session.algorithmType.rawValue.localizedStandardContains(query)
        }
    }

    private var evaluateListStyle: some ListStyle {
        #if os(macOS)
            return InsetListStyle()
        #else
            return InsetGroupedListStyle()
        #endif
    }
}
