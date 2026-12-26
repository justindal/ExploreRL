import SwiftUI

struct RunSettingsApplyBar: View {
    let viewModel: RunSettingsViewModel

    var body: some View {
        HStack(spacing: 10) {
            Button(title) { Task { await viewModel.applyChanges() } }
                .buttonStyle(.capsuleAction)
            Button("Discard", action: viewModel.discardChanges)
                .buttonStyle(.quietCapsuleAction)
                .fixedSize()
        }
        .disabled(viewModel.isLocked)
        .padding(.horizontal, AppLayout.spacing)
        .padding(.vertical, 12)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        .background(AppColor.paper)
    }

    private var title: String {
        if viewModel.isApplying { return "Applying…" }
        let count = viewModel.changeCount
        return count == 1 ? "Apply 1 change" : "Apply \(count) changes"
    }
}
