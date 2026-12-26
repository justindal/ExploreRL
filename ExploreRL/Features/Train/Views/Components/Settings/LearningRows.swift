import SwiftUI

struct LearningRows: View {
    let viewModel: RunSettingsViewModel

    var body: some View {
        RunSettingsGroup(title: "Learning") {
            if viewModel.offersMetroPresets {
                Menu {
                    ForEach(MetroRunnerTrainingPreset.allCases) { preset in
                        Button(preset.rawValue) { viewModel.applyPreset(preset) }
                    }
                } label: {
                    SettingsRowLabel(title: "Start from a preset", accessory: .menu)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppColor.ink)
                .disabled(viewModel.isLocked)
            }
            ForEach(viewModel.editableTopics) { topic in
                SettingsRow(
                    title: topic.title, value: topic.summary(for: viewModel.config),
                    isEmphasized: !viewModel.changedFields(in: .topic(topic)).isEmpty
                ) { viewModel.sheet = .topic(topic) }
            }
        }
    }
}
