import Gymnazo
import SwiftUI

struct TrainView: View {
    @Bindable var viewModel: TrainViewModel
    let envSpecs: [EnvSpec]
    @Binding var navigation: TrainNavigation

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
    }
}
