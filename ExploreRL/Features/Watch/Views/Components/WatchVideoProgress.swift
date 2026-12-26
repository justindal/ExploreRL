import SwiftUI

struct WatchVideoProgress: View {
    let progress: Double
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Making your video")
                    .font(.app(.headline))
                    .foregroundStyle(AppColor.ink)
                Spacer()
                Text(progress, format: .percent.precision(.fractionLength(0)))
                    .font(.app(.subheadline).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(AppColor.secondaryInk)
            }
            ProgressView(value: progress)
                .tint(AppColor.brand)
            Button("Cancel", action: onCancel)
                .buttonStyle(.quietCapsuleAction)
        }
        .padding(22)
        .frame(maxWidth: 380)
        .background(AppColor.paper, in: .rect(cornerRadius: 30, style: .continuous))
        .shadow(color: .black.opacity(0.25), radius: 24, y: 8)
        .padding(16)
    }
}
