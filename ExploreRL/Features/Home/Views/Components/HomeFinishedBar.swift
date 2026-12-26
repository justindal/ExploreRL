import SwiftUI

struct HomeFinishedBar: View {
    @Bindable var vm: TrainViewModel
    let open: () -> Void

    var body: some View {
        HomeHeroBar(
            title: "See the results", detail: "Save it, watch it play or keep training", action: open
        ) {
            Button("Dismiss", systemImage: "xmark") { vm.currentRunID = nil }
                .labelStyle(.iconOnly)
                .font(.app(.body).weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background(.primary.opacity(0.08), in: .circle)
                .contentShape(Circle())
                .buttonStyle(.plain)
        }
    }
}
