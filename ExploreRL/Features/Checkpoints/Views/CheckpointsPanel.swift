import SwiftUI

/// Shows how many checkpoints there are and opens the list of them.
struct CheckpointsPanel: View {
    let source: CheckpointSource
    @State private var showsList = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "flag.fill")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(AppColor.brand)
                .frame(width: 44, height: 44)
                .background(AppColor.brand.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Checkpoints")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Text(source.notice ?? source.summary)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppColor.secondaryInk)
                    .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !source.checkpoints.isEmpty {
                PlayCapsuleButton(title: "View") { showsList = true }
                    .accessibilityLabel("View checkpoints")
            }
        }
        .surfacePanel(padding: 14)
        .sheet(isPresented: $showsList) { CheckpointsView(source: source) }
    }
}
