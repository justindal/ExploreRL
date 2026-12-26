import Gymnazo
import SwiftUI

struct TrainDetailView: View {
    let id: String
    @Bindable var vm: TrainViewModel
    var onOpenRun: (String) -> Void = { _ in }
    @State private var presentation: TrainingRunSheet?
    @State private var showsSettings = false
    @State private var showResetAlert = false
    @State private var persistenceError: String?
    @State private var isLoadingSession = false
    @State private var width = 0.0
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        ZStack { mainContent }
            .animation(.smooth(duration: 0.3), value: isReady)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppColor.paper)
            .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
            #if os(iOS)
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(horizontalSizeClass == .compact ? .hidden : .automatic, for: .tabBar)
                .toolbarBackground(.hidden, for: .navigationBar)
            #else
                .navigationTitle(vm.runName(for: id))
                .toolbar(removing: .title)
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            #endif
            .toolbar {
                if !usesSidePanel {
                    ToolbarItem(placement: toolbarPlacement) { menu.menuIndicator(.hidden).tint(.primary) }
                }
            }
            .sheet(isPresented: settingsSheet) {
                RunSettingsView(environmentID: id, train: vm, isSheet: true)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $presentation, content: sheetContent)
            .overlay {
                if isLoadingSession {
                    ProgressOverlay(message: "Loading session...")
                } else if vm.reloadingEnvs.contains(id) {
                    ProgressOverlay(message: "Applying settings...")
                }
            }
            .alert(
                "Error",
                isPresented: .init(
                    get: { errorMessage != nil },
                    set: { if !$0 { clearError() } }
                )
            ) {
                Button("OK", action: clearError)
            } message: {
                Text(errorMessage ?? "")
            }
            .resetTrainingAlert(isPresented: $showResetAlert, id: id, vm: vm)
            .task(id: id) { await vm.loadEnv(id: id) }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !usesSidePanel, isReady {
                    TrainingDetailBar(id: id, vm: vm, onOpenRun: onOpenRun)
                    .padding(.horizontal, AppLayout.spacing)
                    .padding(.vertical, AppLayout.compactSpacing)
                }
            }
            .animation(.smooth(duration: 0.3), value: vm.isFinished(id))
    }

    @ViewBuilder
    private var mainContent: some View {
        switch loadState {
        case .idle, .loading:
            TrainingStagePlaceholder(id: id, vm: vm, isWide: usesSidePanel)
                .transition(.asymmetric(insertion: .opacity, removal: .heldUntilCovered))
                .zIndex(-1)
        case .loaded(let env) where usesSidePanel:
            TrainingWorkspaceView(
                id: id, env: env, vm: vm, showsSettings: $showsSettings, onOpenRun: onOpenRun,
                onEvaluate: { presentation = .evaluation }
            ) { menu }
        case .loaded(let env):
            TrainingStageView(
                id: id, env: env, vm: vm, onEditSettings: { showsSettings = true },
                onEvaluate: { presentation = .evaluation })
        case .error(let error):
            ContentUnavailableView {
                Label("Failed to load", systemImage: "exclamationmark.triangle")
            } description: {
                Text(error.localizedDescription)
            } actions: {
                Button("Retry", systemImage: "arrow.clockwise") {
                    Task { await vm.loadEnv(id: id) }
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var loadState: EnvLoadState {
        vm.openingSessions[id] == nil ? vm.state(for: id) : .loading
    }

    private var isReady: Bool {
        vm.openingSessions[id] == nil && vm.env(for: id) != nil
    }

    private var menu: some View {
        TrainingRunMenu(
            id: id, vm: vm, presentation: $presentation,
            onEditSettings: { showsSettings = true },
            onReset: { showResetAlert = true }
        )
    }

    @ViewBuilder
    private func sheetContent(_ sheet: TrainingRunSheet) -> some View {
        switch sheet {
        case .evaluation:
            TrainingEvaluationSheet(id: id, train: vm)
        case .info:
            EnvironmentInfo(env: vm.env(for: id))
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationContentInteraction(.scrolls)
        case .save:
            SaveSessionSheet(
                environmentTitle: vm.runName(for: id),
                algorithmType: vm.trainingConfig(for: id).algorithm,
                existingNames: { vm.storage.listSessions().map(\.name) },
                updatableAgent: { vm.updatableAgent(for: id) },
                onSave: { try await vm.saveSession(for: id, name: $0) },
                onUpdate: { try await vm.updateAgent($0.id, from: id) }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        case .load:
            LoadSessionSheet(environmentID: id, onLoad: load)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func load(_ session: SavedSession) {
        isLoadingSession = true
        Task {
            do {
                try await vm.loadSession(session)
            } catch {
                persistenceError = error.localizedDescription
            }
            isLoadingSession = false
        }
    }

    private var errorMessage: String? { persistenceError ?? vm.sessionErrors[id] }

    private func clearError() {
        persistenceError = nil
        vm.sessionErrors[id] = nil
    }

    private var settingsSheet: Binding<Bool> {
        Binding(
            get: { showsSettings && !usesSidePanel },
            set: { showsSettings = $0 }
        )
    }

    private var usesSidePanel: Bool {
        horizontalSizeClass != .compact && verticalSizeClass != .compact
            && width >= TrainingWorkspaceView<TrainingRunMenu>.minimumWidth
    }

    private var toolbarPlacement: ToolbarItemPlacement {
        #if os(iOS)
            .topBarTrailing
        #else
            .automatic
        #endif
    }
}

#Preview {
    TrainDetailView(id: "CartPole", vm: TrainViewModel())
}
