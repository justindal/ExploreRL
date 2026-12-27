import SwiftUI

struct RunSettingsContent: View {
    let viewModel: RunSettingsViewModel
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            VStack(alignment: .leading, spacing: 14) {
                TrainingLengthSection(viewModel: viewModel)
                    .disabled(viewModel.isLocked)
                LiveViewControls(
                    isOn: rendersLive, speed: renderSpeed,
                    onAdjusting: { viewModel.isAdjusting = $0 }
                )
                .runSettingsCard()
                .disabled(!viewModel.canChangeLiveView)
                CheckpointControls(
                    settings: viewModel.config.checkpoints,
                    totalTimesteps: viewModel.config.totalTimesteps,
                    onChange: viewModel.editCheckpoints
                )
                .runSettingsCard()
                .disabled(!viewModel.canChangeLiveView)
                SettingsRow(
                    title: "Early stopping",
                    value: viewModel.config.earlyStopping.summary(
                        environmentGoal: viewModel.environmentGoal),
                    isEmphasized: viewModel.config.earlyStopping.isOn
                ) { viewModel.sheet = .earlyStopping }
                .runSettingsCard()
            }
            if !viewModel.hasProgress {
                EnvironmentRows(viewModel: viewModel)
                AlgorithmPicker(
                    algorithms: viewModel.availableAlgorithms,
                    selection: viewModel.config.algorithm, onSelect: viewModel.selectAlgorithm
                )
                .disabled(viewModel.isLocked)
            }
            LearningRows(viewModel: viewModel)
            if viewModel.hasProgress {
                FixedRows(viewModel: viewModel)
            } else {
                resetButton
            }
        }
    }

    private var rendersLive: Binding<Bool> {
        Binding(
            get: { viewModel.config.renderDuringTraining },
            set: { value in viewModel.editLiveView { $0.renderDuringTraining = value } })
    }

    private var renderSpeed: Binding<Int> {
        Binding(
            get: { viewModel.config.renderFPS },
            set: { value in viewModel.editLiveView { $0.renderFPS = value } })
    }

    private var resetButton: some View {
        Button(action: onReset) {
            Text("Reset to defaults")
                .foregroundStyle(AppColor.declining)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .runSettingsCard()
        .disabled(viewModel.isLocked)
    }
}
