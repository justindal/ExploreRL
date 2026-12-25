import SwiftUI

struct SystemCheckRunButton: View {
    let check: SystemCheckViewModel
    let isAvailable: Bool
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        Group {
            if usesPosters {
                bar
            } else {
                capsule
            }
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, AppLayout.spacing)
        .padding(.vertical, AppLayout.compactSpacing)
        .background(usesPosters ? .clear : AppColor.paper)
    }

    private var bar: some View {
        Button(action: check.start) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.app(.headline))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.app(.footnote))
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Group {
                    if check.isRunning {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "play.fill")
                            .font(.app(.body).weight(.semibold))
                            .foregroundStyle(Color(hex: 0x101B42))
                    }
                }
                .frame(width: 44, height: 44)
                .background(check.isRunning ? .clear : AppColor.signal, in: .circle)
                .opacity(isEnabled || check.isRunning ? 1 : 0.4)
            }
            .padding(.leading, 22)
            .padding(.trailing, 11)
            .padding(.vertical, 11)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .trainingBarSurface()
    }

    private var capsule: some View {
        VStack(spacing: 8) {
            Button(action: check.start) {
                if check.isRunning {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel("Training Cart Pole")
                } else {
                    Text(title)
                }
            }
            .buttonStyle(.capsuleAction)
            .disabled(!isEnabled)
            Text(detail)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .multilineTextAlignment(.center)
        }
    }

    private var isEnabled: Bool { isAvailable && !check.isRunning && !check.isTraining }

    private var title: String {
        if check.isRunning { return "Checking…" }
        return check.speed == nil ? "Run the check" : "Check again"
    }

    private var detail: String {
        if let message = check.errorMessage { return message }
        if !isAvailable { return "Training needs a GPU, and none is available" }
        if check.isTraining { return "Pause your training run first" }
        return "Trains Cart Pole for a few seconds"
    }
}
