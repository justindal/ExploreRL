import SwiftUI

struct SystemCheckSheet: View {
    let viewModel: SettingsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.usesPosters) private var usesPosters

    var body: some View {
        NavigationStack {
            content
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    SystemCheckRunButton(
                        check: check, isAvailable: viewModel.deviceInfo.gpuName != "Unavailable")
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                            .tint(.primary)
                    }
                }
        }
        .animation(.smooth(duration: 0.3), value: check.isRunning)
        #if os(macOS)
            .frame(minWidth: 460, idealWidth: 520, minHeight: 620)
        #endif
        .task(id: scenePhase) {
            while scenePhase == .active, !Task.isCancelled {
                viewModel.loadDeviceInfo()
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { check.cancel() }
        }
        .onChange(of: check.isTraining) { _, isTraining in
            if isTraining { check.cancel() }
        }
        .onDisappear(perform: check.cancel)
    }

    @ViewBuilder
    private var content: some View {
        if usesPosters {
            ModernSystemCheckContent(viewModel: viewModel, headline: headline)
                .environment(\.stageStylesStatusBar, false)
        } else {
            SimplifiedSystemCheckContent(viewModel: viewModel, headline: headline)
        }
    }

    private var headline: SystemCheckHeadline {
        SystemCheckHeadline(
            speed: check.speed, isRunning: check.isRunning, condition: viewModel.condition,
            device: .current)
    }

    private var check: SystemCheckViewModel { viewModel.systemCheck }
}
