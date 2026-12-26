import SwiftUI

struct RunSettingsContent: View {
    let viewModel: RunSettingsViewModel
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            TrainingLengthSection(viewModel: viewModel)
                .disabled(viewModel.isLocked)
            if !viewModel.hasProgress {
                AlgorithmPicker(
                    algorithms: viewModel.availableAlgorithms,
                    selection: viewModel.config.algorithm, onSelect: viewModel.selectAlgorithm
                )
                .disabled(viewModel.isLocked)
            }
            LearningRows(viewModel: viewModel)
            LiveViewRows(viewModel: viewModel)
                .disabled(viewModel.isLocked)
            if viewModel.hasProgress {
                FixedRows(viewModel: viewModel)
            } else {
                EnvironmentRows(viewModel: viewModel)
                resetButton
            }
        }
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
