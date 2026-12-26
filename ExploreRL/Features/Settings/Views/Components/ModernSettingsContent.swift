import SwiftUI

struct ModernSettingsContent: View {
    let viewModel: SettingsViewModel
    @Binding var showsLessons: Bool
    @Binding var trainsSeveral: Bool
    let perform: (SettingsAction) -> Void
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            section("System Check") {
                SystemCheckCard(
                    info: viewModel.deviceInfo, speed: viewModel.systemCheck.speed
                ) { perform(.systemCheck) }
            }
            section("Appearance") {
                AppearanceStylePicker()
                    .surfacePanel()
                AppearanceRows(emphasized: true)
                    .card()
            }
            section("General") {
                SettingsRowGroup {
                    SettingsToggle(
                        title: viewModel.lessonsTitle, detail: "Lessons on how agents learn",
                        isOn: $showsLessons)
                    SettingsToggle(
                        title: "Train several at once",
                        detail: trainsSeveral
                            ? "On, so environments can train together"
                            : "Off, so one environment trains at a time",
                        isOn: $trainsSeveral)
                }
                .card()
            }
            section("Library") {
                SettingsLibraryCard(viewModel: viewModel, perform: perform)
                if let sync { LibrarySyncRows(sync: sync).card() }
            }
            section("Help") {
                SettingsHelpRows(infoURL: viewModel.exploreRLInfoURL, version: nil, perform: perform)
                    .card()
                SettingsResetRows(canDelete: viewModel.canDelete, perform: perform)
                    .card()
            }
            Text("ExploreRL \(viewModel.appVersion)")
                .font(.app(.footnote))
                .foregroundStyle(AppColor.secondaryInk)
                .frame(maxWidth: .infinity)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            SettingsHeading(title: title)
                .padding(.horizontal, 8)
            content()
        }
    }
}

extension View {
    fileprivate func card() -> some View {
        padding(.vertical, 4)
            .surfacePanel(padding: 0, horizontalPadding: 22)
    }
}
