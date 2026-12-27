import SwiftUI

struct RunSettingSheetView: View {
    let sheet: RunSettingsSheet
    let viewModel: RunSettingsViewModel

    var body: some View {
        FittedSheet(
            viewModel.title(for: sheet), detail: viewModel.explanation(for: sheet),
            lockNote: lockNote
        ) {
            if let curve = viewModel.curve(for: sheet) {
                SettingCurveChart(curve: curve)
            }
            if sheet == .topic(.network) {
                NetworkSettingsView(viewModel: viewModel)
            } else if sheet == .earlyStopping {
                EarlyStopControls(
                    settings: viewModel.config.earlyStopping,
                    totalTimesteps: viewModel.config.totalTimesteps,
                    environmentGoal: viewModel.environmentGoal,
                    onChange: viewModel.editEarlyStopping
                )
                .disabled(!viewModel.canChangeLiveView)
            } else {
                sections
            }
            if let title = viewModel.restoreTitle(for: sheet) {
                Button(title) { viewModel.restore(sheet) }
                    .buttonStyle(.quietCapsuleAction)
                    .disabled(viewModel.changedFields(in: sheet).isEmpty)
            }
        }
    }

    private var sections: some View {
        ForEach(viewModel.sections(for: sheet)) { section in
            if let title = section.title {
                SettingsHeading(title: title)
                    .padding(.horizontal, 8)
                    .padding(.bottom, -8)
            }
            SettingsRowGroup {
                ForEach(section.fields) { field in
                    SettingControlRow(
                        field: field, viewModel: viewModel, showsDetail: showsDetails)
                }
            }
            .runSettingsCard()
        }
    }

    private var showsDetails: Bool {
        if case .environment = sheet { return false }
        return true
    }

    private var lockNote: String? {
        let fields = viewModel.sections(for: sheet).flatMap(\.fields)
        let locked = fields.filter { !viewModel.isEditable($0) }
        if locked.isEmpty { return nil }
        if viewModel.isTraining { return "Pause training to change these" }
        return locked.count == fields.count
            ? "Fixed for this run" : "Faded settings are fixed for this run"
    }
}
