import SwiftUI

struct SettingsHelpRows: View {
    let infoURL: URL?
    let version: String?
    let perform: (SettingsAction) -> Void

    var body: some View {
        SettingsRowGroup {
            SettingsRow(title: "Questions and answers") { perform(.questions) }
            SettingsRow(title: "Contact the developer", accessory: .external) { perform(.contact) }
            SettingsRow(title: "Replay the introduction") { perform(.introduction) }
            if let infoURL {
                Link(destination: infoURL) {
                    SettingsRowLabel(title: "About ExploreRL", value: version, accessory: .external)
                }
                .buttonStyle(.plain)
                .foregroundStyle(AppColor.ink)
            }
            SettingsRow(title: "Acknowledgements") { perform(.acknowledgements) }
        }
    }
}

struct SettingsResetRows: View {
    let canDelete: Bool
    let perform: (SettingsAction) -> Void
    @State private var confirmsReset = false
    @Environment(LibrarySyncViewModel.self) private var sync: LibrarySyncViewModel?
    @State private var confirmsDelete = false

    var body: some View {
        SettingsRowGroup {
            SettingsRow(title: "Reset all settings", accessory: .none) { confirmsReset = true }
                .confirmationDialog(
                    "Reset all settings?", isPresented: $confirmsReset, titleVisibility: .visible
                ) {
                    Button("Reset", role: .destructive) { perform(.reset) }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text(
                        "This restores every preference to its default. Saved agents and iCloud sync stay as they are."
                    )
                }
            Button { confirmsDelete = true } label: {
                SettingsRowLabel(title: "Delete all saved agents", accessory: .none)
            }
            .buttonStyle(.plain)
            .foregroundStyle(AppColor.declining)
            .opacity(canDelete ? 1 : 0.4)
            .disabled(!canDelete)
            .confirmationDialog(
                "Delete all saved agents?", isPresented: $confirmsDelete, titleVisibility: .visible
            ) {
                Button("Delete All", role: .destructive) { perform(.deleteAgents) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(
                    sync?.isOn == true
                        ? "This deletes them from iCloud and all your devices, and your recent runs from this one. It cannot be undone."
                        : "This also deletes your recent runs and cannot be undone.")
            }
        }
    }
}
