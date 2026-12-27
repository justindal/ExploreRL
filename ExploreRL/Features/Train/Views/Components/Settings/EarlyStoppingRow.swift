import SwiftUI

struct EarlyStoppingRow: View {
    let viewModel: RunSettingsViewModel

    var body: some View {
        SettingsRow(
            title: "Early stopping",
            value: viewModel.config.earlyStopping.summary(
                environmentGoal: viewModel.environmentGoal),
            isEmphasized: viewModel.config.earlyStopping.isOn
        ) { viewModel.sheet = .earlyStopping }
        .runSettingsCard()
    }
}
