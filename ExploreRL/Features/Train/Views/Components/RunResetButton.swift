import SwiftUI

struct RunResetButton: View {
    let id: String
    @Bindable var vm: TrainViewModel
    @State private var showsConfirmation = false

    var body: some View {
        Button("Reset Training", systemImage: "arrow.counterclockwise") { showsConfirmation = true }
            .labelStyle(.iconOnly)
            .font(.app(.body).weight(.semibold))
            .foregroundStyle(.primary)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .buttonStyle(.plain)
            .disabled(vm.isResetting(id: id))
            .opacity(vm.isResetting(id: id) ? 0.4 : 1)
            .resetTrainingAlert(isPresented: $showsConfirmation, id: id, vm: vm)
    }
}

extension View {
    func resetTrainingAlert(
        isPresented: Binding<Bool>, id: String, vm: TrainViewModel
    ) -> some View {
        alert("Reset \(vm.runName(for: id))?", isPresented: isPresented) {
            Button("Reset", role: .destructive) {
                Task { await vm.resetTraining(for: id) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears the run's progress and reloads the environment. Saved agents are kept.")
        }
    }
}
