import Gymnazo
import SwiftUI

struct TrainView: View {
    @Bindable var viewModel: TrainViewModel
    let envSpecs: [EnvSpec]
    @Binding var sessionToLoad: SavedSession?
    @Binding var navigation: TrainNavigation
    @State private var loadError: String?
    @State private var isLoadingSession = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        NavigationStack(path: $navigation.path) {
            EnvironmentListView(specs: envSpecs, vm: viewModel) {
                navigation.selectedEnvironmentID = $0
            }
                .navigationTitle("Train")
                .runBarInset()
                .navigationDestination(for: String.self) { envID in
                    TrainDetailView(id: envID, vm: viewModel) { navigation.selectedEnvironmentID = $0 }
                }
        }
        .overlay {
            if isLoadingSession, horizontalSizeClass == .regular {
                ProgressOverlay(message: "Loading session...")
            }
        }
        .onChange(of: sessionToLoad, initial: true) { _, newSession in
            handleSessionLoad(newSession)
        }
        .alert("Load Failed", isPresented: loadFailedBinding) {
            Button("OK") { loadError = nil }
        } message: {
            Text(loadError ?? "")
        }
    }

    private var loadFailedBinding: Binding<Bool> {
        .init(
            get: { loadError != nil },
            set: { if !$0 { loadError = nil } }
        )
    }

    private func handleSessionLoad(_ session: SavedSession?) {
        guard let session else { return }
        sessionToLoad = nil
        isLoadingSession = true
        Task {
            do {
                try await viewModel.loadSession(session)
                navigation.selectedEnvironmentID = session.environmentID
            } catch {
                loadError = error.localizedDescription
            }
            isLoadingSession = false
        }
    }
}
