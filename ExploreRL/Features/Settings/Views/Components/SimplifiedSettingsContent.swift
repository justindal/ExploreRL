import SwiftUI

struct SimplifiedSettingsContent: View {
    let viewModel: SettingsViewModel
    @Binding var showsLessons: Bool
    @Binding var trainsSeveral: Bool
    let perform: (SettingsAction) -> Void
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            section("Appearance") {
                AppearanceStylePicker()
                AppearanceRows()
            }
            section("General") {
                SettingsRowGroup {
                    SettingsToggle(title: viewModel.lessonsTitle, isOn: $showsLessons)
                    SettingsToggle(title: "Train several at once", isOn: $trainsSeveral)
                    SettingsRow(title: "System Check", value: viewModel.condition.shortTitle) {
                        perform(.systemCheck)
                    }
                }
            }
            section("Library") {
                SettingsRowGroup {
                    SettingsRow(
                        title: viewModel.isExporting ? "Exporting…" : "Export all agents",
                        value: viewModel.sessionCount.formatted()
                    ) { perform(.exportAgents) }
                    .disabled(!viewModel.canExport)
                    .opacity(viewModel.canExport ? 1 : 0.4)
                    SettingsRow(title: "Import agents") { perform(.importAgents) }
                    if let sync { LibrarySyncRows(sync: sync) }
                }
            }
            section("Help") {
                SettingsHelpRows(
                    infoURL: viewModel.exploreRLInfoURL, version: viewModel.appVersion,
                    perform: perform)
            }
            SettingsResetRows(canDelete: viewModel.canDelete, perform: perform)
        }
        .padding(.horizontal, 4)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SettingsHeading(title: title)
            content()
        }
    }
}
