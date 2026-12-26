import SwiftUI

struct FloatingTrainingBar: View {
    let id: String
    @Bindable var vm: TrainViewModel
    let trainingConfig: TrainingConfig
    let trainingState: TrainingState
    @State private var showsContinuation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                summary
                if trainingState.currentTimestep > 0 {
                    RunResetButton(id: id, vm: vm)
                }
                primaryButton
            }

            if let notice {
                Text(notice.text)
                    .font(.app(.caption))
                    .foregroundStyle(notice.color)
                    .padding(.trailing, 16)
                    .padding(.bottom, 8)
            }
        }
        .padding(.leading, 26)
        .padding(.trailing, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: 520)
        .trainingBarSurface()
        .sheet(isPresented: $showsContinuation) {
            ContinueTrainingSheet(id: id, vm: vm)
                .presentationDetents([.medium])
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(vm.runHeadline(for: id))
                .font(.app(.headline))
                .foregroundStyle(.primary)
            Text(stepsText)
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var primaryButton: some View {
        Button(primaryAction.title, systemImage: primaryAction.symbol, action: performPrimaryAction)
            .labelStyle(.iconOnly)
            .font(.app(.title2))
            .foregroundStyle(.primary)
            .frame(width: 60, height: 60)
            .background { ProgressRing(progress: progress, isWorking: vm.isSettingUp(id)) }
            .contentShape(Circle())
            .buttonStyle(.plain)
            .contentTransition(.symbolEffect(.replace))
            .disabled(!isPrimaryEnabled)
            .opacity(isPrimaryEnabled ? 1 : 0.4)
            .keyboardShortcut(.return, modifiers: .command)
    }

    private var primaryAction: PrimaryAction {
        if trainingState.status == .training { return .pause }
        if needsExtension { return .extend }
        return trainingState.currentTimestep > 0 ? .resume : .start
    }

    private var isPrimaryEnabled: Bool {
        switch primaryAction {
        case .pause: true
        case .extend: policy.isAllowed && vm.canSnapshot(id)
        case .resume, .start: policy.isAllowed && !isResetting
        }
    }

    private func performPrimaryAction() {
        switch primaryAction {
        case .pause: Task { await vm.pauseTraining(for: id) }
        case .extend: showsContinuation = true
        case .resume, .start: vm.startTraining(for: id)
        }
    }

    private var stepsText: String {
        if vm.isCompiling(id) { return "One-time setup for this run" }
        let total = trainingConfig.totalTimesteps.formatted()
        guard trainingState.currentTimestep > 0 else { return "\(total) steps" }
        return "\(trainingState.currentTimestep.formatted()) of \(total) steps"
    }

    private var needsExtension: Bool {
        trainingState.currentTimestep > 0
            && trainingState.currentTimestep >= trainingConfig.totalTimesteps
    }

    private var progress: Double {
        trainingState.progress(totalTimesteps: trainingConfig.totalTimesteps)
    }

    private var notice: (text: String, color: Color)? {
        if case .failed(let error) = trainingState.status { return (error, AppColor.declining) }
        if vm.isRefilling(id) {
            return ("Refilling the agent's memory before it learns again.", .secondary)
        }
        if let message = vm.autoSaveNotices[id] { return (message, .secondary) }
        if let message = trainingState.statusMessage { return (message, .primary) }
        if trainingState.status != .training, let reason = policy.reason {
            return (reason, .secondary)
        }
        return nil
    }

    private var policy: TrainingPolicy {
        vm.trainingPolicy(for: id)
    }

    private var isResetting: Bool {
        vm.isResetting(id: id)
    }
}

private enum PrimaryAction {
    case start, pause, resume, extend

    var title: String {
        switch self {
        case .start: "Start"
        case .pause: "Pause"
        case .resume: "Resume"
        case .extend: "Continue"
        }
    }

    var symbol: String {
        self == .pause ? "pause.fill" : "play.fill"
    }
}
